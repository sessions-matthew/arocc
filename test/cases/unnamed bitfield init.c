int g;

struct S1 {
    unsigned a : 4;
    unsigned : 2;
    int *p;
};
struct S1 s1 = { 1, &g };

struct Inner {
    int x;
    int y;
};
struct S2 {
    unsigned a : 4;
    unsigned : 2;
    struct Inner in;
};
struct S2 s2 = { 1, { 2, 3 } };

struct S3 {
    unsigned : 3;
    struct {
        int x;
        int *p;
    };
};
struct S3 s3 = { 7, &g };

union U1 {
    unsigned : 4;
    int *p;
};
union U1 u1 = { &g };

struct S4 {
    unsigned a : 4;
    unsigned : 2;
};
struct S4 s4 = { 1, 2 };

union U2 {
    unsigned : 4;
};
union U2 u2 = { 1 };

struct S5 {
    unsigned a : 4;
    unsigned : 2;
    unsigned b : 4;
    unsigned : 3;
    int *p;
};
struct S5 s5 = { .a = 1, 2, &g };

/** manifest:
syntax

unnamed bitfield init.c:40:21: warning: excess elements in struct initializer [-Wexcess-initializers]
unnamed bitfield init.c:45:17: warning: excess elements in union initializer [-Wexcess-initializers]
*/
