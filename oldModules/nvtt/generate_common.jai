
AT_COMPILE_TIME :: true;

#if AT_COMPILE_TIME {
    #run,stallable {
        set_build_options_dc(.{do_output=false});
        if !generate_bindings(BINDINGS_OS) {
            compiler_set_workspace_status(.FAILED);
        }
    }
} else {
    #import "System";

    main :: () {
        set_working_directory(path_strip_filename(get_path_of_running_executable()));
        if !generate_bindings(BINDINGS_OS) {
            exit(1);
        }
    }
}

TYPES_TO_OMIT :: string.[
    "Context", // Because it currently causes a name conflict in Windows debug type information with our jai context. So we keep using the legacy name "Compressor"
];

TYPES_WITHOUT_TYPE_INFO :: string.[
    "Surface",
];

TYPES_WITHOUT_PROCEDURE_TYPE_INFO :: string.[
    "CubeSurface",
    "Compressor",
];

generate_bindings :: ($for_os: Operating_System_Tag) -> bool {
    output_filename: string;
    opts: Generate_Bindings_Options;
    opts.os = for_os;
    {
        using opts;
        array_add(*source_files,  "nvtt.h");
        array_add(*flatten_namespaces, "nvtt");

        visitor = nvtt_visitor;

        array_add(*extra_clang_arguments, "-x", "c++");
        #if for_os == .PS5 {
            output_filename = set_ps5_options(*opts);
        } else if for_os == {
            case .WINDOWS;
                array_add(*extra_clang_arguments, "-DWIN32_LEAN_AND_MEAN");
                array_add(*libraries,             .{filename="nvtt", identifier="libnvtt"});
                output_filename                   = "windows.jai";
            case .LINUX;
                array_add(*libraries,             .{filename="libnvtt"});
                array_add(*library_search_paths,  "linux");
                output_filename                   = "linux.jai";
            case .MACOS;
                array_add(*libraries,             .{filename="libnvtt"});
                array_add(*library_search_paths,  "macos");
                output_filename                   = "macos.jai";
            case;
                assert(false);
        }

        auto_detect_enum_prefixes = true;
        alias_original_enum_names = false;
        log_stripped_declarations = false;
        generate_compile_time_struct_checks = false;
    }

    return generate_bindings(opts, output_filename);
}

begin_end_string_args: [..]*Declaration;

nvtt_visitor :: (decl: *Declaration, parent_decl: *Declaration) -> Declaration_Visit_Result {
    if !parent_decl {
        if array_find(TYPES_TO_OMIT, decl.name) {
            decl.decl_flags |= .OMIT_FROM_OUTPUT;
            return .STOP;
        }
    }

    if array_find(TYPES_WITHOUT_TYPE_INFO, decl.name) {
        decl.decl_flags |= .TYPE_INFO_NONE;
    } else if array_find(TYPES_WITHOUT_PROCEDURE_TYPE_INFO, decl.name) {
        decl.decl_flags |= .TYPE_INFO_PROCEDURES_ARE_VOID_POINTERS;
    }

    return .RECURSE;
}

#import "Basic";
#import "Compiler";
#import "File";
#import "String";
