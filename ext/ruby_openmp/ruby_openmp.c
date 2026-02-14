#include <ruby.h>
#include <ruby/thread.h>
#include <omp.h>
#include <stdlib.h>
#include <math.h>

static VALUE mRubyOpenMP;
static VALUE cParallel;

static double *ruby_array_to_doubles(VALUE array, long len) {
    double *buf = (double *)malloc(sizeof(double) * len);
    if (!buf) rb_raise(rb_eNoMemError, "failed to allocate memory");
    for (long i = 0; i < len; i++)
        buf[i] = NUM2DBL(rb_ary_entry(array, i));
    return buf;
}

static int parse_threads_option(VALUE opts) {
    if (NIL_P(opts)) return -1;
    VALUE v = rb_hash_aref(opts, ID2SYM(rb_intern("threads")));
    return NIL_P(v) ? -1 : NUM2INT(v);
}

static VALUE rb_omp_get_max_threads(VALUE self) { return INT2NUM(omp_get_max_threads()); }
static VALUE rb_omp_get_num_procs(VALUE self)   { return INT2NUM(omp_get_num_procs()); }

static VALUE rb_omp_set_num_threads(VALUE self, VALUE num) {
    int n = NUM2INT(num);
    if (n < 1) rb_raise(rb_eArgError, "thread count must be >= 1");
    omp_set_num_threads(n);
    return num;
}

static VALUE rb_thread_info(VALUE self) {
    VALUE h = rb_hash_new();
    rb_hash_aset(h, ID2SYM(rb_intern("max_threads")), INT2NUM(omp_get_max_threads()));
    rb_hash_aset(h, ID2SYM(rb_intern("num_procs")),   INT2NUM(omp_get_num_procs()));
    rb_hash_aset(h, ID2SYM(rb_intern("dynamic")),     omp_get_dynamic() ? Qtrue : Qfalse);
    rb_hash_aset(h, ID2SYM(rb_intern("nested")),      omp_get_max_active_levels() > 1 ? Qtrue : Qfalse);
    return h;
}

/* Parallel Sum */

typedef struct { double *values; long len; double result; int num_threads; } sum_args_t;

static void *omp_sum_work(void *arg) {
    sum_args_t *a = (sum_args_t *)arg;
    double sum = 0.0;
    if (a->num_threads > 0) omp_set_num_threads(a->num_threads);
    #pragma omp parallel for reduction(+:sum) schedule(static)
    for (long i = 0; i < a->len; i++) sum += a->values[i];
    a->result = sum;
    return NULL;
}

static VALUE rb_parallel_sum(int argc, VALUE *argv, VALUE self) {
    VALUE array, opts;
    rb_scan_args(argc, argv, "1:", &array, &opts);
    Check_Type(array, T_ARRAY);

    long len = RARRAY_LEN(array);
    if (len == 0) return DBL2NUM(0.0);

    double *values = ruby_array_to_doubles(array, len);
    sum_args_t args = { values, len, 0.0, parse_threads_option(opts) };
    rb_thread_call_without_gvl(omp_sum_work, &args, NULL, NULL);
    free(values);
    return DBL2NUM(args.result);
}

/* Parallel Min / Max */

typedef struct { double *values; long len; double result; } minmax_args_t;

static void *omp_min_work(void *arg) {
    minmax_args_t *a = (minmax_args_t *)arg;
    double val = a->values[0];
    #pragma omp parallel for reduction(min:val) schedule(static)
    for (long i = 1; i < a->len; i++)
        if (a->values[i] < val) val = a->values[i];
    a->result = val;
    return NULL;
}

static void *omp_max_work(void *arg) {
    minmax_args_t *a = (minmax_args_t *)arg;
    double val = a->values[0];
    #pragma omp parallel for reduction(max:val) schedule(static)
    for (long i = 1; i < a->len; i++)
        if (a->values[i] > val) val = a->values[i];
    a->result = val;
    return NULL;
}

static VALUE rb_parallel_minmax(VALUE self, VALUE array, void *(*work)(void *)) {
    Check_Type(array, T_ARRAY);
    long len = RARRAY_LEN(array);
    if (len == 0) return Qnil;

    double *values = ruby_array_to_doubles(array, len);
    minmax_args_t args = { values, len, 0.0 };
    rb_thread_call_without_gvl(work, &args, NULL, NULL);
    free(values);
    return DBL2NUM(args.result);
}

static VALUE rb_parallel_min(VALUE self, VALUE array) { return rb_parallel_minmax(self, array, omp_min_work); }
static VALUE rb_parallel_max(VALUE self, VALUE array) { return rb_parallel_minmax(self, array, omp_max_work); }

/* Parallel Sort */

static int cmp_dbl(const void *a, const void *b) {
    double da = *(const double *)a, db = *(const double *)b;
    return (da > db) - (da < db);
}

typedef struct { double *values; double *temp; long len; } sort_args_t;

static void *omp_sort_work(void *arg) {
    sort_args_t *a = (sort_args_t *)arg;
    long len = a->len;
    double *values = a->values, *temp = a->temp;

    int nthreads = omp_get_max_threads();
    long chunk = (len + nthreads - 1) / nthreads;
    if (chunk < 1) chunk = 1;

    #pragma omp parallel
    {
        int tid = omp_get_thread_num();
        long s = tid * chunk, e = s + chunk;
        if (e > len) e = len;
        if (s < len) qsort(values + s, e - s, sizeof(double), cmp_dbl);
    }

    for (long w = chunk; w < len; w *= 2) {
        for (long i = 0; i < len; i += 2 * w) {
            long left = i, mid = left + w, right = mid + w;
            if (mid > len) mid = len;
            if (right > len) right = len;
            long l = left, r = mid, k = left;
            while (l < mid && r < right)
                temp[k++] = (values[l] <= values[r]) ? values[l++] : values[r++];
            while (l < mid)   temp[k++] = values[l++];
            while (r < right) temp[k++] = values[r++];
        }
        double *swap = values; values = temp; temp = swap;
    }

    a->values = values;
    a->temp = temp;
    return NULL;
}

static VALUE rb_parallel_sort(VALUE self, VALUE array) {
    Check_Type(array, T_ARRAY);
    long len = RARRAY_LEN(array);
    if (len <= 1) return rb_ary_dup(array);

    double *values = ruby_array_to_doubles(array, len);
    double *temp = (double *)malloc(sizeof(double) * len);
    if (!temp) { free(values); rb_raise(rb_eNoMemError, "failed to allocate memory"); }

    sort_args_t args = { values, temp, len };
    rb_thread_call_without_gvl(omp_sort_work, &args, NULL, NULL);

    VALUE result = rb_ary_new_capa(len);
    for (long i = 0; i < len; i++)
        rb_ary_push(result, DBL2NUM(args.values[i]));
    free(args.values);
    free(args.temp);
    return result;
}

/* Parallel Compute */

enum { OP_SQUARE, OP_SQRT, OP_DOUBLE, OP_NEGATE, OP_ABS };

typedef struct { double *in; double *out; long len; int op; } compute_args_t;

static void *omp_compute_work(void *arg) {
    compute_args_t *a = (compute_args_t *)arg;
    #pragma omp parallel for schedule(static)
    for (long i = 0; i < a->len; i++) {
        switch (a->op) {
            case OP_SQUARE: a->out[i] = a->in[i] * a->in[i]; break;
            case OP_SQRT:   a->out[i] = sqrt(a->in[i]);       break;
            case OP_DOUBLE: a->out[i] = a->in[i] * 2.0;      break;
            case OP_NEGATE: a->out[i] = -(a->in[i]);          break;
            case OP_ABS:    a->out[i] = fabs(a->in[i]);       break;
            default:        a->out[i] = a->in[i];             break;
        }
    }
    return NULL;
}

static VALUE rb_parallel_compute(VALUE self, VALUE array, VALUE op_sym) {
    Check_Type(array, T_ARRAY);
    long len = RARRAY_LEN(array);
    if (len == 0) return rb_ary_new();

    int op = -1;
    ID id = SYM2ID(op_sym);
    if      (id == rb_intern("square")) op = OP_SQUARE;
    else if (id == rb_intern("sqrt"))   op = OP_SQRT;
    else if (id == rb_intern("double")) op = OP_DOUBLE;
    else if (id == rb_intern("negate")) op = OP_NEGATE;
    else if (id == rb_intern("abs"))    op = OP_ABS;
    else rb_raise(rb_eArgError, "unknown op. Use :square, :sqrt, :double, :negate, or :abs");

    double *in  = ruby_array_to_doubles(array, len);
    double *out = (double *)malloc(sizeof(double) * len);
    if (!out) { free(in); rb_raise(rb_eNoMemError, "failed to allocate memory"); }

    compute_args_t args = { in, out, len, op };
    rb_thread_call_without_gvl(omp_compute_work, &args, NULL, NULL);

    VALUE result = rb_ary_new_capa(len);
    for (long i = 0; i < len; i++)
        rb_ary_push(result, DBL2NUM(out[i]));
    free(in);
    free(out);
    return result;
}

/* Parallel Dot Product */

typedef struct { double *a; double *b; long len; double result; } dot_args_t;

static void *omp_dot_work(void *arg) {
    dot_args_t *d = (dot_args_t *)arg;
    double dot = 0.0;
    #pragma omp parallel for reduction(+:dot) schedule(static)
    for (long i = 0; i < d->len; i++) dot += d->a[i] * d->b[i];
    d->result = dot;
    return NULL;
}

static VALUE rb_parallel_dot_product(VALUE self, VALUE arr_a, VALUE arr_b) {
    Check_Type(arr_a, T_ARRAY);
    Check_Type(arr_b, T_ARRAY);
    long len = RARRAY_LEN(arr_a);
    if (len != RARRAY_LEN(arr_b)) rb_raise(rb_eArgError, "arrays must be the same length");
    if (len == 0) return DBL2NUM(0.0);

    double *a = ruby_array_to_doubles(arr_a, len);
    double *b = ruby_array_to_doubles(arr_b, len);
    dot_args_t args = { a, b, len, 0.0 };
    rb_thread_call_without_gvl(omp_dot_work, &args, NULL, NULL);
    free(a);
    free(b);
    return DBL2NUM(args.result);
}

/* Init */

void Init_ruby_openmp(void) {
    mRubyOpenMP = rb_define_module("RubyOpenMP");
    cParallel   = rb_define_class_under(mRubyOpenMP, "Parallel", rb_cObject);

    rb_define_singleton_method(mRubyOpenMP, "max_threads", rb_omp_get_max_threads, 0);
    rb_define_singleton_method(mRubyOpenMP, "threads=",    rb_omp_set_num_threads,  1);
    rb_define_singleton_method(mRubyOpenMP, "num_procs",   rb_omp_get_num_procs,    0);
    rb_define_singleton_method(mRubyOpenMP, "thread_info", rb_thread_info,          0);

    rb_define_singleton_method(cParallel, "sum",         rb_parallel_sum,         -1);
    rb_define_singleton_method(cParallel, "min",         rb_parallel_min,          1);
    rb_define_singleton_method(cParallel, "max",         rb_parallel_max,          1);
    rb_define_singleton_method(cParallel, "sort",        rb_parallel_sort,         1);
    rb_define_singleton_method(cParallel, "compute",     rb_parallel_compute,      2);
    rb_define_singleton_method(cParallel, "dot_product", rb_parallel_dot_product,  2);
}
