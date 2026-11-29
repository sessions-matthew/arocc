#define PRIM_CAT(a, ...) a ## __VA_ARGS__
#define CAT(a, ...) PRIM_CAT(a, __VA_ARGS__)
#define MC_1(m, a, ...) m(a)
#define MC_2(m, a, ...) CAT(m(a), MC_1(m, __VA_ARGS__,))
#define MAP_N(N, ...) CAT(MC_, N)(__VA_ARGS__,)
#define PFX(x) _ ## x
#define DASH(...) MAP_N(2, PFX, __VA_ARGS__)
#define INST(i, c) CAT(DT_N_INST, DASH(i, c))
#define DT_N_INST_0_foo_P_bar 3
#define CAT3(a, b, c) a ## b ## c
#define PROP(n, p) CAT3(n, _P_, p)
#define VAL PROP(INST(0, foo), bar)
#define ALIAS VAL
#define DOUBLE() (VAL + VAL)

#if ALIAS != VAL
#error "hideset leaked across #if macro expansions"
#endif

int check[DOUBLE() == 6 ? 1 : -1];

/** manifest:
syntax
*/
