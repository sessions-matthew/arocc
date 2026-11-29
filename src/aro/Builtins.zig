const std = @import("std");

const Compilation = @import("Compilation.zig");
const LangOpts = @import("LangOpts.zig");
const Parser = @import("Parser.zig");
const Target = @import("Target.zig");
const TypeStore = @import("TypeStore.zig");
const QualType = TypeStore.QualType;
const Builder = TypeStore.Builder;
const TypeDescription = @import("Builtins/TypeDescription.zig");
const properties = @import("Builtins/properties.zig");

const BuiltinProperties = struct {
    param_str: []const u8 = "",
    language: properties.Language = .all_languages,
    attributes: properties.Attributes = .{},
    header: properties.Header = .none,
    features: ?[]const u8 = null,
};

const DefFiles = struct {
    const aarch64 = @embedFile("Builtins/aarch64.def");
    const amdgcn = @embedFile("Builtins/amdgcn.def");
    const arm = @embedFile("Builtins/arm.def");
    const bpf = @embedFile("Builtins/bpf.def");
    const common = @embedFile("Builtins/common.def");
    const hexagon = @embedFile("Builtins/hexagon.def");
    const loongarch = @embedFile("Builtins/loongarch.def");
    const mips = @embedFile("Builtins/mips.def");
    const neon = @embedFile("Builtins/neon.def");
    const nvptx = @embedFile("Builtins/nvptx.def");
    const powerpc = @embedFile("Builtins/powerpc.def");
    const riscv = @embedFile("Builtins/riscv.def");
    const s390x = @embedFile("Builtins/s390x.def");
    const ve = @embedFile("Builtins/ve.def");
    const wasm = @embedFile("Builtins/wasm.def");
    const x86_64 = @embedFile("Builtins/x86_64.def");
    const x86 = @embedFile("Builtins/x86.def");
    const xcore = @embedFile("Builtins/xcore.def");
};

const DefArch = enum {
    aarch64,
    amdgcn,
    arm,
    bpf,
    common,
    hexagon,
    loongarch,
    mips,
    neon,
    nvptx,
    powerpc,
    riscv,
    s390x,
    ve,
    wasm,
    x86_64,
    x86,
    xcore,
};

/// Tags explicitly handled by Parser/eval for target-independent builtins.
pub const CommonTag = enum {
    other,
    __atomic_add_fetch,
    __atomic_and_fetch,
    __atomic_compare_exchange,
    __atomic_compare_exchange_n,
    __atomic_exchange,
    __atomic_exchange_n,
    __atomic_fetch_add,
    __atomic_fetch_and,
    __atomic_fetch_nand,
    __atomic_fetch_or,
    __atomic_fetch_sub,
    __atomic_fetch_xor,
    __atomic_load,
    __atomic_load_n,
    __atomic_nand_fetch,
    __atomic_or_fetch,
    __atomic_signal_fence,
    __atomic_store,
    __atomic_store_n,
    __atomic_sub_fetch,
    __atomic_thread_fence,
    __atomic_xor_fetch,
    __builtin_add_overflow,
    __builtin_bit_cast,
    __builtin_bitoffsetof,
    __builtin_choose_expr,
    __builtin_complex,
    __builtin_constant_p,
    __builtin_convertvector,
    __builtin_elementwise_abs,
    __builtin_elementwise_add_sat,
    __builtin_elementwise_bitreverse,
    __builtin_elementwise_canonicalize,
    __builtin_elementwise_ceil,
    __builtin_elementwise_clzg,
    __builtin_elementwise_copysign,
    __builtin_elementwise_cos,
    __builtin_elementwise_ctzg,
    __builtin_elementwise_exp,
    __builtin_elementwise_exp2,
    __builtin_elementwise_floor,
    __builtin_elementwise_fma,
    __builtin_elementwise_fshl,
    __builtin_elementwise_fshr,
    __builtin_elementwise_ldexp,
    __builtin_elementwise_log,
    __builtin_elementwise_log10,
    __builtin_elementwise_log2,
    __builtin_elementwise_max,
    __builtin_elementwise_maximumnum,
    __builtin_elementwise_min,
    __builtin_elementwise_minimumnum,
    __builtin_elementwise_nearbyint,
    __builtin_elementwise_popcount,
    __builtin_elementwise_pow,
    __builtin_elementwise_rint,
    __builtin_elementwise_round,
    __builtin_elementwise_roundeven,
    __builtin_elementwise_sin,
    __builtin_elementwise_sqrt,
    __builtin_elementwise_sub_sat,
    __builtin_elementwise_trunc,
    __builtin_inf,
    __builtin_inff,
    __builtin_infl,
    __builtin_isinf,
    __builtin_isinf_sign,
    __builtin_isnan,
    __builtin_mul_overflow,
    __builtin_nan,
    __builtin_nondeterministic_value,
    __builtin_nontemporal_load,
    __builtin_nontemporal_store,
    __builtin_offsetof,
    __builtin_reduce_add,
    __builtin_reduce_and,
    __builtin_reduce_max,
    __builtin_reduce_min,
    __builtin_reduce_mul,
    __builtin_reduce_or,
    __builtin_reduce_xor,
    __builtin_shufflevector,
    __builtin_sub_overflow,
    __builtin_types_compatible_p,
    __builtin_va_arg,
    __builtin_va_arg_pack,
    __builtin_va_arg_pack_len,
    __builtin_va_start,
    __c11_atomic_compare_exchange_strong,
    __c11_atomic_compare_exchange_weak,
    __c11_atomic_exchange,
    __c11_atomic_fetch_add,
    __c11_atomic_fetch_and,
    __c11_atomic_fetch_nand,
    __c11_atomic_fetch_or,
    __c11_atomic_fetch_sub,
    __c11_atomic_fetch_xor,
    __c11_atomic_init,
    __c11_atomic_is_lock_free,
    __c11_atomic_load,
    __c11_atomic_signal_fence,
    __c11_atomic_store,
    __c11_atomic_thread_fence,
    __sync_add_and_fetch,
    __sync_and_and_fetch,
    __sync_bool_compare_and_swap,
    __sync_fetch_and_add,
    __sync_fetch_and_and,
    __sync_fetch_and_nand,
    __sync_fetch_and_or,
    __sync_fetch_and_sub,
    __sync_fetch_and_xor,
    __sync_lock_release,
    __sync_lock_test_and_set,
    __sync_nand_and_fetch,
    __sync_or_and_fetch,
    __sync_sub_and_fetch,
    __sync_swap,
    __sync_val_compare_and_swap,
    __sync_xor_and_fetch,
    __va_start,
    va_start,
};

pub const Aarch64Tag = enum {
    other,
    __builtin_arm_ldrex,
    __builtin_arm_ldaex,
    __builtin_arm_strex,
    __builtin_arm_stlex,
};

pub const ArmTag = enum {
    other,
    __builtin_arm_ldrex,
    __builtin_arm_ldrexd,
    __builtin_arm_ldaex,
    __builtin_arm_strex,
    __builtin_arm_strexd,
    __builtin_arm_stlex,
};

pub const Tag = union(enum) {
    common: CommonTag,
    aarch64: Aarch64Tag,
    arm: ArmTag,
    other,
};

pub const Expanded = struct {
    tag: Tag,
    qt: QualType,
    language: properties.Language = .all_languages,
    attributes: properties.Attributes = .{},
    header: properties.Header = .none,
};

const Builtins = @This();

_name_to_type_map: std.StringHashMapUnmanaged(Expanded) = .{},
_def_index: std.StringHashMapUnmanaged(FromName) = .{},
_indexed_arch: ?std.Target.Cpu.Arch = null,

pub fn deinit(b: *Builtins, gpa: std.mem.Allocator) void {
    b._name_to_type_map.deinit(gpa);
    b._def_index.deinit(gpa);
}

fn specForSize(comp: *const Compilation, size_bits: u32) TypeStore.Builder.Specifier {
    var qt: QualType = .short;
    if (qt.bitSizeof(comp) == size_bits) return .short;

    qt = .int;
    if (qt.bitSizeof(comp) == size_bits) return .int;

    qt = .long;
    if (qt.bitSizeof(comp) == size_bits) return .long;

    qt = .long_long;
    if (qt.bitSizeof(comp) == size_bits) return .long_long;

    unreachable;
}

fn createType(desc: TypeDescription, it: *TypeDescription.TypeIterator, comp: *Compilation) !QualType {
    var parser: Parser = undefined;
    parser.comp = comp;
    var builder: TypeStore.Builder = .{ .parser = &parser, .error_on_invalid = true };
    var actual_suffix = desc.suffix;

    var require_native_int32 = false;
    var require_native_int64 = false;
    for (desc.prefix) |prefix| {
        switch (prefix) {
            .L => builder.combine(.long, 0) catch unreachable,
            .LL => builder.combine(.long_long, 0) catch unreachable,
            .LLL => builder.combine(.int128, 0) catch unreachable,
            .Z => require_native_int32 = true,
            .W => require_native_int64 = true,
            .N => {
                std.debug.assert(desc.spec == .i);
                if (!comp.target.isLP64()) {
                    builder.combine(.long, 0) catch unreachable;
                }
            },
            .O => {
                builder.combine(.long, 0) catch unreachable;
                if (comp.target.os.tag != .opencl) {
                    builder.combine(.long, 0) catch unreachable;
                }
            },
            .S => builder.combine(.signed, 0) catch unreachable,
            .U => builder.combine(.unsigned, 0) catch unreachable,
            .I => {
                // Todo: compile-time constant integer
            },
        }
    }
    switch (desc.spec) {
        .v => builder.combine(.void, 0) catch unreachable,
        .b => builder.combine(.bool, 0) catch unreachable,
        .c => builder.combine(.char, 0) catch unreachable,
        .s => builder.combine(.short, 0) catch unreachable,
        .i => {
            if (require_native_int32) {
                builder.combine(specForSize(comp, 32), 0) catch unreachable;
            } else if (require_native_int64) {
                builder.combine(specForSize(comp, 64), 0) catch unreachable;
            } else {
                switch (builder.type) {
                    .int128, .sint128, .uint128 => {},
                    else => builder.combine(.int, 0) catch unreachable,
                }
            }
        },
        .h => builder.combine(.fp16, 0) catch unreachable,
        .x => builder.combine(.float16, 0) catch unreachable,
        .y => builder.combine(.bf16, 0) catch unreachable,
        .m => builder.combine(.mfp8, 0) catch unreachable,
        .f => builder.combine(.float, 0) catch unreachable,
        .d => {
            if (builder.type == .long_long) {
                builder.type = .float128;
            } else {
                builder.combine(.double, 0) catch unreachable;
            }
        },
        .z => {
            std.debug.assert(builder.type == .none);
            builder.type = Builder.fromType(comp, comp.type_store.size);
        },
        .w => {
            std.debug.assert(builder.type == .none);
            builder.type = Builder.fromType(comp, comp.type_store.wchar);
        },
        .F => {
            std.debug.assert(builder.type == .none);
            builder.type = Builder.fromType(comp, comp.type_store.ns_constant_string);
        },
        .a => {
            std.debug.assert(builder.type == .none);
            std.debug.assert(desc.suffix.len == 0);
            builder.type = Builder.fromType(comp, comp.type_store.va_list);
        },
        .A => {
            std.debug.assert(builder.type == .none);
            std.debug.assert(desc.suffix.len == 0);
            var va_list = comp.type_store.va_list;
            std.debug.assert(!va_list.is(comp, .array));
            builder.type = Builder.fromType(comp, va_list);
        },
        .V => |element_count| {
            std.debug.assert(desc.suffix.len == 0);
            var child_desc = it.next().?;
            actual_suffix = child_desc.suffix;
            child_desc.suffix = &.{};
            const elem_qt = try createType(child_desc, undefined, comp);
            const vector_qt = try comp.type_store.put(comp.gpa, .{ .vector = .{
                .elem = elem_qt,
                .len = element_count,
            } });
            builder.type = .{ .other = vector_qt };
        },
        .q => {
            // Todo: scalable vector
            return .invalid;
        },
        .Q => {
            // Todo: target builtin type
            return .invalid;
        },
        .E => {
            // Todo: ext_vector (OpenCL vector)
            return .invalid;
        },
        .X => |child| {
            builder.combine(.complex, 0) catch unreachable;
            switch (child) {
                .float => builder.combine(.float, 0) catch unreachable,
                .double => builder.combine(.double, 0) catch unreachable,
                .longdouble => {
                    builder.combine(.long, 0) catch unreachable;
                    builder.combine(.double, 0) catch unreachable;
                },
            }
        },
        .Y => {
            std.debug.assert(builder.type == .none);
            std.debug.assert(desc.suffix.len == 0);
            builder.type = Builder.fromType(comp, comp.type_store.ptrdiff);
        },
        .P => {
            std.debug.assert(builder.type == .none);
            if (comp.type_store.file.isInvalid()) {
                return comp.type_store.file;
            }
            builder.type = Builder.fromType(comp, comp.type_store.file);
        },
        .J => {
            std.debug.assert(builder.type == .none);
            std.debug.assert(desc.suffix.len == 0);
            if (comp.type_store.jmp_buf.isInvalid()) {
                return comp.type_store.jmp_buf;
            }
            builder.type = Builder.fromType(comp, comp.type_store.jmp_buf);
        },
        .SJ => {
            std.debug.assert(builder.type == .none);
            std.debug.assert(desc.suffix.len == 0);
            if (comp.type_store.sigjmp_buf.isInvalid()) {
                return comp.type_store.sigjmp_buf;
            }
            builder.type = Builder.fromType(comp, comp.type_store.sigjmp_buf);
        },
        .K => {
            std.debug.assert(builder.type == .none);
            if (comp.type_store.ucontext_t.isInvalid()) {
                return comp.type_store.ucontext_t;
            }
            builder.type = Builder.fromType(comp, comp.type_store.ucontext_t);
        },
        .p => {
            std.debug.assert(builder.type == .none);
            std.debug.assert(desc.suffix.len == 0);
            builder.type = Builder.fromType(comp, comp.type_store.pid_t);
        },
    }
    for (actual_suffix) |suffix| {
        switch (suffix) {
            .@"*" => |address_space| {
                _ = address_space; // TODO: handle address space
                const pointer_qt = try comp.type_store.put(comp.gpa, .{ .pointer = .{
                    .child = builder.finish() catch unreachable,
                } });

                builder.@"const" = null;
                builder.@"volatile" = null;
                builder.restrict = null;
                builder.type = .{ .other = pointer_qt };
            },
            .C => builder.@"const" = 0,
            .D => builder.@"volatile" = 0,
            .R => builder.restrict = 0,
        }
    }
    return builder.finish() catch unreachable;
}

fn createBuiltin(comp: *Compilation, param_str: []const u8) !QualType {
    var it = TypeDescription.TypeIterator.init(param_str);

    const ret_ty_desc = it.next().?;
    const ret_ty = try createType(ret_ty_desc, &it, comp);
    var param_count: usize = 0;
    var params: [32]TypeStore.Type.Func.Param = undefined;
    while (it.next()) |desc| : (param_count += 1) {
        params[param_count] = .{ .name_tok = 0, .qt = try createType(desc, &it, comp), .name = .empty, .node = .null };
    }

    return comp.type_store.put(comp.gpa, .{ .func = .{
        .return_type = ret_ty,
        .kind = if (properties.isVarArgs(param_str)) .variadic else .normal,
        .params = params[0..param_count],
    } });
}

/// Asserts that the builtin has already been created
pub fn lookup(b: *const Builtins, name: []const u8) Expanded {
    return b._name_to_type_map.get(name).?;
}

pub fn getOrCreate(b: *Builtins, comp: *Compilation, name: []const u8) !?Expanded {
    if (b._name_to_type_map.get(name)) |expanded| return expanded;

    const builtin = fromName(comp, name) orelse return null;
    if (builtin.features) |_| {
        // TODO check features
    }

    try b._name_to_type_map.ensureUnusedCapacity(comp.gpa, 1);
    const expanded: Expanded = .{
        .tag = builtin.tag,
        .qt = try createBuiltin(comp, builtin.param_str),
        .attributes = builtin.attributes,
        .header = builtin.header,
        .language = builtin.language,
    };
    b._name_to_type_map.putAssumeCapacity(name, expanded);
    return expanded;
}

pub const FromName = struct {
    tag: Tag,
    param_str: []const u8,
    language: properties.Language = .all_languages,
    attributes: properties.Attributes = .{},
    header: properties.Header = .none,
    features: ?[]const u8 = null,
};

pub fn fromName(comp: *Compilation, name: []const u8) ?FromName {
    if (name.len == 0) return null;
    if (comp.builtins._indexed_arch != comp.target.cpu.arch) {
        comp.builtins.populateIndex(comp.gpa, comp.target.cpu.arch) catch {
            return fromNameUncached(comp.target.cpu.arch, name);
        };
    }
    return comp.builtins._def_index.get(name);
}

fn populateIndex(b: *Builtins, gpa: std.mem.Allocator, cpu_arch: std.Target.Cpu.Arch) std.mem.Allocator.Error!void {
    b._def_index.clearRetainingCapacity();
    try b._def_index.ensureTotalCapacity(gpa, 3600);
    // Insert lower-priority arch tables first so higher-priority matches win on overwrite.
    switch (cpu_arch) {
        .aarch64, .aarch64_be => {
            b.indexArch(.neon);
            b.indexArch(.aarch64);
        },
        .amdgcn => b.indexArch(.amdgcn),
        .arm, .armeb, .thumb, .thumbeb => {
            b.indexArch(.neon);
            b.indexArch(.arm);
        },
        .bpfeb, .bpfel => b.indexArch(.bpf),
        .hexagon => b.indexArch(.hexagon),
        .loongarch32, .loongarch64 => b.indexArch(.loongarch),
        .mips64, .mips64el, .mips, .mipsel => b.indexArch(.mips),
        .nvptx, .nvptx64 => b.indexArch(.nvptx),
        .powerpc64, .powerpc64le, .powerpc, .powerpcle => b.indexArch(.powerpc),
        .riscv32, .riscv32be, .riscv64, .riscv64be => b.indexArch(.riscv),
        .s390x => b.indexArch(.s390x),
        .ve => b.indexArch(.ve),
        .wasm32, .wasm64 => b.indexArch(.wasm),
        .xcore => b.indexArch(.xcore),
        .x86_64 => {
            b.indexArch(.x86);
            b.indexArch(.x86_64);
        },
        .x86 => b.indexArch(.x86),
        else => {},
    }
    b.indexArch(.common);
    b._indexed_arch = cpu_arch;
}

fn indexArch(b: *Builtins, comptime arch: DefArch) void {
    var def_it: DefIterator = .{ .def_bytes = @field(DefFiles, @tagName(arch)) };
    while (def_it.next()) |entry| {
        b._def_index.putAssumeCapacity(entry.name, makeFromName(arch, entry.name, entry.props));
    }
}

fn fromNameUncached(cpu_arch: std.Target.Cpu.Arch, name: []const u8) ?FromName {
    if (fromNameExtra(name, .common)) |found| return found;
    switch (cpu_arch) {
        .aarch64, .aarch64_be => {
            if (fromNameExtra(name, .aarch64)) |found| return found;
            if (fromNameExtra(name, .neon)) |found| return found;
        },
        .amdgcn => if (fromNameExtra(name, .amdgcn)) |found| return found,
        .arm, .armeb, .thumb, .thumbeb => {
            if (fromNameExtra(name, .arm)) |found| return found;
            if (fromNameExtra(name, .neon)) |found| return found;
        },
        .bpfeb, .bpfel => if (fromNameExtra(name, .bpf)) |found| return found,
        .hexagon => if (fromNameExtra(name, .hexagon)) |found| return found,
        .loongarch32, .loongarch64 => if (fromNameExtra(name, .loongarch)) |found| return found,
        .mips64, .mips64el, .mips, .mipsel => if (fromNameExtra(name, .mips)) |found| return found,
        .nvptx, .nvptx64 => if (fromNameExtra(name, .nvptx)) |found| return found,
        .powerpc64, .powerpc64le, .powerpc, .powerpcle => if (fromNameExtra(name, .powerpc)) |found| return found,
        .riscv32, .riscv32be, .riscv64, .riscv64be => if (fromNameExtra(name, .riscv)) |found| return found,
        .s390x => if (fromNameExtra(name, .s390x)) |found| return found,
        .ve => if (fromNameExtra(name, .ve)) |found| return found,
        .wasm32, .wasm64 => if (fromNameExtra(name, .wasm)) |found| return found,
        .xcore => if (fromNameExtra(name, .xcore)) |found| return found,
        .x86_64 => {
            if (fromNameExtra(name, .x86_64)) |found| return found;
            if (fromNameExtra(name, .x86)) |found| return found;
        },
        .x86 => if (fromNameExtra(name, .x86)) |found| return found,
        else => {},
    }
    return null;
}

fn tagForBuiltin(comptime arch: DefArch, name: []const u8) Tag {
    @setEvalBranchQuota(10_000);
    return switch (arch) {
        .common => .{ .common = std.meta.stringToEnum(CommonTag, name) orelse .other },
        .aarch64 => .{ .aarch64 = std.meta.stringToEnum(Aarch64Tag, name) orelse .other },
        .arm => .{ .arm = std.meta.stringToEnum(ArmTag, name) orelse .other },
        else => .other,
    };
}

fn makeFromName(comptime arch: DefArch, name: []const u8, props: BuiltinProperties) FromName {
    return .{
        .tag = tagForBuiltin(arch, name),
        .param_str = props.param_str,
        .header = props.header,
        .language = props.language,
        .attributes = props.attributes,
        .features = props.features orelse if (arch == .neon) "neon" else null,
    };
}

fn fromNameExtra(name: []const u8, comptime arch: DefArch) ?FromName {
    const def_bytes = @field(DefFiles, @tagName(arch));
    const builtin = lookupInDef(def_bytes, name) orelse return null;
    return makeFromName(arch, name, builtin);
}

fn trimWs(s: []const u8) []const u8 {
    return std.mem.trim(u8, s, " \t\r");
}

fn parseQuotedString(raw: []const u8) []const u8 {
    const trimmed = trimWs(raw);
    std.debug.assert(trimmed.len >= 2 and trimmed[0] == '"' and trimmed[trimmed.len - 1] == '"');
    return trimmed[1 .. trimmed.len - 1];
}

fn parseAttributes(raw: []const u8, attrs: *properties.Attributes) void {
    const trimmed = trimWs(raw);
    std.debug.assert(std.mem.startsWith(u8, trimmed, ".{") and trimmed[trimmed.len - 1] == '}');
    const body = trimmed[2 .. trimmed.len - 1];
    var it = std.mem.tokenizeScalar(u8, body, ',');
    while (it.next()) |item| {
        const kv = trimWs(item);
        if (kv.len == 0) continue;
        const eq_idx = std.mem.findScalar(u8, kv, '=').?;
        var field_name = trimWs(kv[0..eq_idx]);
        if (field_name.len > 0 and field_name[0] == '.') field_name = field_name[1..];
        if (std.mem.startsWith(u8, field_name, "@\"") and field_name[field_name.len - 1] == '"') {
            field_name = field_name[2 .. field_name.len - 1];
        }
        const val_str = trimWs(kv[eq_idx + 1 ..]);
        const val = if (std.mem.eql(u8, val_str, "true"))
            true
        else if (std.mem.eql(u8, val_str, "false"))
            false
        else
            unreachable;

        const attr_info = comptime @typeInfo(properties.Attributes).@"struct";
        inline for (attr_info.field_names, attr_info.field_types) |attr_name, attr_type| {
            if (attr_type == bool and std.mem.eql(u8, field_name, attr_name)) {
                @field(attrs, attr_name) = val;
                break;
            }
        } else unreachable;
    }
}

fn parseProperties(def_bytes: []const u8, start: usize) struct { props: BuiltinProperties, next_pos: usize } {
    var props: BuiltinProperties = .{};
    var pos = start;
    while (pos < def_bytes.len) {
        const nl = std.mem.findScalarPos(u8, def_bytes, pos, '\n') orelse def_bytes.len;
        const line = std.mem.trimEnd(u8, def_bytes[pos..nl], "\r");
        const next_pos = if (nl < def_bytes.len) nl + 1 else nl;
        const trimmed = trimWs(line);
        if (trimmed.len == 0 or trimmed[0] == '#') {
            pos = next_pos;
            continue;
        }
        // Builtin names sit at column 0; only indented property lines belong to the current entry.
        if (trimmed[0] != '.' or (line[0] != ' ' and line[0] != '\t')) break;

        const eq_idx = std.mem.findScalar(u8, trimmed, '=').?;
        const prop_name = trimWs(trimmed[0..eq_idx]);
        const prop_val = trimmed[eq_idx + 1 ..];

        if (std.mem.eql(u8, prop_name, ".param_str")) {
            props.param_str = parseQuotedString(prop_val);
        } else if (std.mem.eql(u8, prop_name, ".features")) {
            props.features = parseQuotedString(prop_val);
        } else if (std.mem.eql(u8, prop_name, ".header")) {
            const enum_name = trimWs(prop_val);
            std.debug.assert(enum_name.len > 1 and enum_name[0] == '.');
            props.header = std.meta.stringToEnum(properties.Header, enum_name[1..]).?;
        } else if (std.mem.eql(u8, prop_name, ".language")) {
            const enum_name = trimWs(prop_val);
            std.debug.assert(enum_name.len > 1 and enum_name[0] == '.');
            props.language = std.meta.stringToEnum(properties.Language, enum_name[1..]).?;
        } else if (std.mem.eql(u8, prop_name, ".attributes")) {
            parseAttributes(prop_val, &props.attributes);
        } else {
            unreachable;
        }
        pos = next_pos;
    }
    return .{ .props = props, .next_pos = pos };
}

fn lookupInDef(def_bytes: []const u8, name: []const u8) ?BuiltinProperties {
    if (name.len == 0 or name[0] == '#' or name[0] == '.' or name[0] == ' ' or name[0] == '\t') {
        return null;
    }
    var pos: usize = 0;
    while (std.mem.findPos(u8, def_bytes, pos, name)) |idx| {
        const at_line_start = idx == 0 or def_bytes[idx - 1] == '\n';
        if (at_line_start) {
            const after = idx + name.len;
            const nl = std.mem.findScalarPos(u8, def_bytes, after, '\n') orelse def_bytes.len;
            if (trimWs(def_bytes[after..nl]).len == 0) {
                const next_pos = if (nl < def_bytes.len) nl + 1 else nl;
                return parseProperties(def_bytes, next_pos).props;
            }
        }
        pos = idx + 1;
    }
    return null;
}

const DefIterator = struct {
    def_bytes: []const u8,
    pos: usize = 0,

    const Entry = struct {
        name: []const u8,
        props: BuiltinProperties,
    };

    fn next(it: *DefIterator) ?Entry {
        while (it.pos < it.def_bytes.len) {
            const nl = std.mem.findScalarPos(u8, it.def_bytes, it.pos, '\n') orelse it.def_bytes.len;
            const line = trimWs(it.def_bytes[it.pos..nl]);
            const next_pos = if (nl < it.def_bytes.len) nl + 1 else nl;
            if (line.len == 0 or line[0] == '#') {
                it.pos = next_pos;
                continue;
            }
            const parsed = parseProperties(it.def_bytes, next_pos);
            it.pos = parsed.next_pos;
            return .{ .name = line, .props = parsed.props };
        }
        return null;
    }
};

test "all builtins" {
    var total_count: usize = 0;
    inline for (@typeInfo(DefArch).@"enum".field_names) |arch_name| {
        const def_bytes = @field(DefFiles, arch_name);
        var def_it: DefIterator = .{ .def_bytes = def_bytes };
        while (def_it.next()) |entry| {
            total_count += 1;
            {
                var it = TypeDescription.TypeIterator.init(entry.props.param_str);
                while (it.next()) |_| {}
            }
            if (entry.props.features) |feature_string| {
                const corrected_name = comptime if (std.mem.eql(u8, arch_name, "x86_64")) "x86" else if (std.mem.eql(u8, arch_name, "neon")) "aarch64" else arch_name;
                if (comptime !@hasDecl(std.Target, corrected_name)) {
                    std.debug.panic("unexpected features on arch {s}\n", .{arch_name});
                } else {
                    const features = &@field(std.Target, corrected_name).all_features;

                    var it = std.mem.tokenizeAny(u8, feature_string, "()|,");

                    outer: while (it.next()) |feature| {
                        for (features) |valid_feature| {
                            if (std.mem.eql(u8, feature, valid_feature.name)) continue :outer;
                        }
                        std.debug.panic("unknown feature {s} on {s}\n", .{ feature, entry.name });
                    }
                }
            }
        }
    }
    try std.testing.expect(total_count > 13_000);

    var comp = try Compilation.init(.testing);
    defer comp.deinit();
    inline for (@typeInfo(CommonTag).@"enum".field_names) |name| {
        if (comptime !std.mem.eql(u8, name, "other")) {
            try std.testing.expect(lookupInDef(DefFiles.common, name) != null);
        }
    }
    inline for (@typeInfo(Aarch64Tag).@"enum".field_names) |name| {
        if (comptime !std.mem.eql(u8, name, "other")) {
            try std.testing.expect(lookupInDef(DefFiles.aarch64, name) != null);
        }
    }
    inline for (@typeInfo(ArmTag).@"enum".field_names) |name| {
        if (comptime !std.mem.eql(u8, name, "other")) {
            try std.testing.expect(lookupInDef(DefFiles.arm, name) != null);
        }
    }
    const printf_b = fromName(&comp, "printf").?;
    try std.testing.expectEqual(properties.Header.stdio, printf_b.header);
    try std.testing.expectEqualStrings("icC*.", printf_b.param_str);
    try std.testing.expect(printf_b.attributes.lib_function_without_prefix);
    const nan_b = fromName(&comp, "__builtin_nan").?;
    try std.testing.expect(nan_b.tag == .common and nan_b.tag.common == .__builtin_nan);
    try std.testing.expect(nan_b.attributes.const_evaluable);
    try std.testing.expect(fromName(&comp, "__not_a_real_builtin_name") == null);
    try std.testing.expect(fromName(&comp, "") == null);
}
