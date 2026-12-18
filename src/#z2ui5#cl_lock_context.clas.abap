CLASS /z2ui5/cl_lock_context DEFINITION
  PUBLIC
  CREATE PUBLIC.

  PUBLIC SECTION.

    " Environment-abstracted character/format constants. Callers must read
    " these from z2ui5_cl_util instead of referencing cl_abap_char_utilities /
    " cl_abap_format directly, so the dependency on those SAP standard classes
    " lives in exactly one place (this class' class_constructor) and can be
    " ported once for non-ABAP runtimes (e.g. transpiled JS).
    CLASS-DATA cv_char_util_newline        TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_char_util_cr_lf          TYPE c LENGTH 2 READ-ONLY.
    CLASS-DATA cv_char_util_horizontal_tab TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_char_util_charsize       TYPE i          READ-ONLY.
    CLASS-DATA cv_format_e_xml_attr             TYPE i          READ-ONLY.

    " RTTI type-kind / kind / visibility constants, so callers can branch on
    " stored type_kind/kind fields without referencing cl_abap_typedescr /
    " cl_abap_objectdescr directly.
    CLASS-DATA cv_typedescr_typekind_table   TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_dref    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_oref    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_struct1 TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_struct2 TYPE c LENGTH 1 READ-ONLY.

    " the three elementary kinds whose JSON form is not their ABAP form
    " (ISO date/time strings, ISO timestamps) - what a caller converting a
    " scalar between the two representations has to branch on
    CLASS-DATA cv_typedescr_typekind_date    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_time    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_packed  TYPE c LENGTH 1 READ-ONLY.

    " the elementary kinds a caller has to tell apart to write a value into
    " a file and to read it back (the XLSX reader and writer): text, a
    " NUMC with its leading zeros, bytes
    CLASS-DATA cv_typedescr_typekind_char    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_num     TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_string  TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_hex     TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_xstring TYPE c LENGTH 1 READ-ONLY.

    CLASS-DATA cv_typedescr_kind_struct      TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_kind_elem        TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_kind_ref         TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_objectdescr_public         TYPE c LENGTH 1 READ-ONLY.

    CLASS-METHODS class_constructor.

    TYPES:
      BEGIN OF ty_s_name_value,
        n TYPE string,
        v TYPE string,
      END OF ty_s_name_value.
    TYPES ty_t_name_value TYPE STANDARD TABLE OF ty_s_name_value WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_token,
        key      TYPE string,
        text     TYPE string,
        visible  TYPE abap_bool,
        selkz    TYPE abap_bool,
        editable TYPE abap_bool,
      END OF ty_s_token.
    TYPES ty_t_token TYPE STANDARD TABLE OF ty_s_token WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_range,
        sign   TYPE c LENGTH 1,
        option TYPE c LENGTH 2,
        low    TYPE string,
        high   TYPE string,
      END OF ty_s_range.
    TYPES ty_t_range TYPE STANDARD TABLE OF ty_s_range WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_filter_multi,
        name            TYPE string,
        t_range         TYPE ty_t_range,
        t_token         TYPE ty_t_token,
        t_token_added   TYPE ty_t_token,
        t_token_removed TYPE ty_t_token,
      END OF ty_s_filter_multi.
    TYPES ty_t_filter_multi TYPE STANDARD TABLE OF ty_s_filter_multi WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_msg,
        text       TYPE string,
        id         TYPE string,
        no         TYPE string,
        type       TYPE string,
        v1         TYPE string,
        v2         TYPE string,
        v3         TYPE string,
        v4         TYPE string,
        timestampl TYPE timestampl,
        t_meta     TYPE ty_t_name_value,
      END OF ty_s_msg,
      ty_t_msg TYPE STANDARD TABLE OF ty_s_msg WITH DEFAULT KEY.

    CLASS-METHODS msg_get_t
      IMPORTING
        !val          TYPE any
        !val2         TYPE any OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    " depth guards the mutual recursion between these two (an include whose
    " expansion reaches itself would otherwise be an unbounded stack).
    " Optional and last in the list, so every existing caller is unaffected
    CLASS-METHODS rtti_get_t_attri_by_include
      IMPORTING
        !type         TYPE REF TO cl_abap_datadescr
        depth         TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE abap_component_tab.

    CLASS-METHODS expand_components
      IMPORTING
        val           TYPE abap_component_tab
        depth         TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE abap_component_tab.

    "! Renders a filter as the WHERE clause of a dynamic SELECT.
    "! Never raises: an entry without a range, without a name or with a
    "! name of other characters than letters, digits, _ and / is left
    "! out, and so is a range line with an unknown option. An empty
    "! option counts as EQ, option and sign are read in any case. Quotes
    "! in the values are doubled; an excluding line is written as its
    "! negation and joined with AND.
    "! @parameter val       | the filter; only name and t_range of an entry are read, the tokens are not
    "! @parameter with_null | abap_true: an including row EQ with an empty value also selects NULL - ( A = '' OR A IS NULL ), for a column a join or a later added field left without value
    "! @parameter result    | the conditions without the word WHERE, e.g. ( A = '1' OR A = '2' ) AND ( B LIKE 'X%' ESCAPE '#' ); empty when no entry has a range
    CLASS-METHODS filter_get_sql_where
      IMPORTING
        val           TYPE ty_t_filter_multi
        with_null     TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS rtti_get_classname_by_ref
      IMPORTING
        val           TYPE REF TO object
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS c_trim_upper
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS c_trim
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS rtti_get_t_attri_by_oref
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_attrdescr_tab.

    CLASS-METHODS rtti_get_t_attri_by_any
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE cl_abap_structdescr=>component_table.

    "! The type of the name - raises z2ui5_cx_lock_error where there is
    "! none, where describe_by_name ends the program
    CLASS-METHODS rtti_describe_by_name
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO cl_abap_typedescr.

    CLASS-METHODS rtti_get_type_kind
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS rtti_check_clike
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    CLASS-METHODS c_starts_with
      IMPORTING
        val           TYPE clike
        prefix        TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! whether a type kind is a number: i, int1, int2, int8, p, f,
    "! decfloat16, decfloat34 - the one list the number checks share. int8
    "! by its value `8`, a constant lower releases do not have. Public for
    "! a caller that holds the type kind of a component, not its value
    CLASS-METHODS rtti_check_typekind_number
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    " ========== Lock Extensions ==========

    " ========== Number Range ==========

    " ========== Change Documents ==========

    " ========== Background Job ==========

    " ========== Email ==========

    TYPES:
      BEGIN OF ty_syst,
        index TYPE i,
        pagno TYPE i,
        tabix TYPE i,
        tfill TYPE i,
        tlopc TYPE i,
        tmaxl TYPE i,
        toccu TYPE i,
        ttabc TYPE i,
        tstis TYPE i,
        ttabi TYPE i,
        dbcnt TYPE i,
        fdpos TYPE i,
        colno TYPE i,
        linct TYPE i,
        linno TYPE i,
        linsz TYPE i,
        pagct TYPE i,
        macol TYPE i,
        marow TYPE i,
        tleng TYPE i,
        sfoff TYPE i,
        willi TYPE i,
        lilli TYPE i,
        subrc TYPE i,
        fleng TYPE i,
        cucol TYPE i,
        curow TYPE i,
        lsind TYPE i,
        listi TYPE i,
        stepl TYPE i,
        tpagi TYPE i,
        winx1 TYPE i,
        winy1 TYPE i,
        winx2 TYPE i,
        winy2 TYPE i,
        winco TYPE i,
        winro TYPE i,
        windi TYPE i,
        srows TYPE i,
        scols TYPE i,
        loopc TYPE i,
        folen TYPE i,
        fodec TYPE i,
        tzone TYPE i,
        dayst TYPE c LENGTH 1,
        ftype TYPE c LENGTH 1,
        appli TYPE x LENGTH 2,
        fdayw TYPE int1,
        ccurs TYPE p LENGTH 9 DECIMALS 0,
        ccurt TYPE p LENGTH 9 DECIMALS 0,
        debug TYPE c LENGTH 1,
        ctype TYPE c LENGTH 1,
        input TYPE c LENGTH 1,
        langu TYPE c LENGTH 1,
        modno TYPE i,
        batch TYPE c LENGTH 1,
        binpt TYPE c LENGTH 1,
        calld TYPE c LENGTH 1,
        dynnr TYPE c LENGTH 4,
        dyngr TYPE c LENGTH 4,
        newpa TYPE c LENGTH 1,
        pri40 TYPE c LENGTH 1,
        rstrt TYPE c LENGTH 1,
        wtitl TYPE c LENGTH 1,
        cpage TYPE i,
        dbnam TYPE c LENGTH 20,
        mandt TYPE c LENGTH 3,
        prefx TYPE c LENGTH 3,
        fmkey TYPE c LENGTH 3,
        pexpi TYPE n LENGTH 1,
        prini TYPE n LENGTH 1,
        primm TYPE c LENGTH 1,
        prrel TYPE c LENGTH 1,
        playo TYPE c LENGTH 5,
        prbig TYPE c LENGTH 1,
        playp TYPE c LENGTH 1,
        prnew TYPE c LENGTH 1,
        prlog TYPE c LENGTH 1,
        pdest TYPE c LENGTH 4,
        plist TYPE c LENGTH 12,
        pauth TYPE n LENGTH 2,
        prdsn TYPE c LENGTH 6,
        pnwpa TYPE c LENGTH 1,
        callr TYPE c LENGTH 8,
        repi2 TYPE c LENGTH 40,
        rtitl TYPE c LENGTH 70,
        prrec TYPE c LENGTH 12,
        prtxt TYPE c LENGTH 68,
        prabt TYPE c LENGTH 12,
        lpass TYPE c LENGTH 4,
        nrpag TYPE c LENGTH 1,
        paart TYPE c LENGTH 16,
        prcop TYPE n LENGTH 3,
        batzs TYPE c LENGTH 1,
        bspld TYPE c LENGTH 1,
        brep4 TYPE c LENGTH 4,
        batzo TYPE c LENGTH 1,
        batzd TYPE c LENGTH 1,
        batzw TYPE c LENGTH 1,
        batzm TYPE c LENGTH 1,
        ctabl TYPE c LENGTH 4,
        dbsys TYPE c LENGTH 10,
        dcsys TYPE c LENGTH 4,
        macdb TYPE c LENGTH 4,
        sysid TYPE c LENGTH 8,
        opsys TYPE c LENGTH 10,
        pfkey TYPE c LENGTH 20,
        saprl TYPE c LENGTH 4,
        tcode TYPE c LENGTH 20,
        ucomm TYPE c LENGTH 70,
        cfwae TYPE c LENGTH 5,
        chwae TYPE c LENGTH 5,
        spono TYPE n LENGTH 10,
        sponr TYPE n LENGTH 10,
        waers TYPE c LENGTH 5,
        cdate TYPE d,
        datum TYPE d,
        slset TYPE c LENGTH 14,
        subty TYPE x LENGTH 1,
        subcs TYPE c LENGTH 1,
        group TYPE c LENGTH 1,
        ffile TYPE c LENGTH 8,
        uzeit TYPE t,
        dsnam TYPE c LENGTH 8,
        tabid TYPE c LENGTH 8,
        tfdsn TYPE c LENGTH 8,
        uname TYPE c LENGTH 12,
        lstat TYPE c LENGTH 16,
        abcde TYPE c LENGTH 26,
        marky TYPE c LENGTH 1,
        sfnam TYPE c LENGTH 30,
        tname TYPE c LENGTH 30,
        msgli TYPE c LENGTH 60,
        title TYPE c LENGTH 70,
        entry TYPE c LENGTH 72,
        lisel TYPE c LENGTH 255,
        uline TYPE c LENGTH 255,
        xcode TYPE c LENGTH 70,
        cprog TYPE c LENGTH 40,
        xprog TYPE c LENGTH 40,
        xform TYPE c LENGTH 30,
        ldbpg TYPE c LENGTH 40,
        tvar0 TYPE c LENGTH 20,
        tvar1 TYPE c LENGTH 20,
        tvar2 TYPE c LENGTH 20,
        tvar3 TYPE c LENGTH 20,
        tvar4 TYPE c LENGTH 20,
        tvar5 TYPE c LENGTH 20,
        tvar6 TYPE c LENGTH 20,
        tvar7 TYPE c LENGTH 20,
        tvar8 TYPE c LENGTH 20,
        tvar9 TYPE c LENGTH 20,
        msgid TYPE c LENGTH 20,
        msgty TYPE c LENGTH 1,
        msgno TYPE n LENGTH 3,
        msgv1 TYPE c LENGTH 50,
        msgv2 TYPE c LENGTH 50,
        msgv3 TYPE c LENGTH 50,
        msgv4 TYPE c LENGTH 50,
        oncom TYPE c LENGTH 1,
        vline TYPE c LENGTH 1,
        winsl TYPE c LENGTH 79,
        staco TYPE i,
        staro TYPE i,
        datar TYPE c LENGTH 1,
        host  TYPE c LENGTH 32,
        locdb TYPE c LENGTH 1,
        locop TYPE c LENGTH 1,
        datlo TYPE d,
        timlo TYPE t,
        zonlo TYPE c LENGTH 6,
      END OF ty_syst.

    CLASS-METHODS context_get_sy
      RETURNING
        VALUE(result) TYPE ty_syst.

    CLASS-METHODS check_abap_cloud
      RETURNING
        VALUE(result) TYPE abap_bool.

    " the system fields sy_get hands out, in the types SYST gives them
    TYPES:
      BEGIN OF ty_s_sy,
        datum TYPE d,
        uzeit TYPE t,
        uname TYPE c LENGTH 12,
        sysid TYPE c LENGTH 8,
        saprl TYPE c LENGTH 4,
      END OF ty_s_sy.

    " THE one place that reads a system field for its VALUE - date, time,
    " user, system id, release. Every other class asks here
    " (sy_get( )-uname), for two reasons: ABAP for Cloud Development reports
    " the old system fields on every statement that names one ("The old
    " variant of SY-DATUM should not be used ..."), so one reader is one
    " finding per field instead of one per use; and the day one of them
    " has to come from another API, it changes here and nowhere else.
    " Not meant: sy-subrc, sy-tabix and sy-index - those are the result of
    " the statement before them and have to be read where it stands
    CLASS-METHODS sy_get
      RETURNING
        VALUE(result) TYPE ty_s_sy.

    CLASS-METHODS uuid_get_c32
      RETURNING
        VALUE(result) TYPE string.

    " abap_true for values that can be rendered into a text without a
    " conversion dump - the elementary types. Anything structured (struct,
    " table, reference) must be excluded before a generic `|{ val }|`.
    CLASS-METHODS rtti_check_printable
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    " The source-code position an exception was raised at, as
    " `<program> / <include> / line <n>`; empty when the runtime supplies
    " none. Wraps cx_root->get_source_position so the dependency on the SAP
    " standard exception API stays inside this class. This is what identifies
    " the failing method for exceptions that carry no text of their own -
    " a CX_SY_MOVE_CAST_ERROR only says which types did not match, the
    " position says where.
    CLASS-METHODS error_get_source_position
      IMPORTING
        val           TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE string.

    " Every public, non-static, non-constant attribute of an exception that
    " has a printable value - the class-specific payload the text alone does
    " not carry (source/target type of a cast error, the offending value of a
    " conversion error, DB object of an SQL error, ...). The general cx_root
    " attributes (PREVIOUS, TEXTID, IS_RESUMABLE, KERNEL_ERRID) are skipped -
    " the caller renders them itself or they carry no information.
    CLASS-METHODS error_get_attributes
      IMPORTING
        val           TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    CLASS-METHODS msg_map
      IMPORTING
        name          TYPE clike
        val           TYPE data
        msg           TYPE ty_s_msg
      RETURNING
        VALUE(result) TYPE ty_s_msg.

    " ========== Enqueue/Dequeue Locks ==========

    TYPES:
      BEGIN OF ty_s_lock_param,
        name  TYPE c LENGTH 30,
        value TYPE string,
      END OF ty_s_lock_param.
    TYPES ty_t_lock_param TYPE STANDARD TABLE OF ty_s_lock_param WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_lock,
        lock_object TYPE string,
        argument    TYPE string,
        user        TYPE string,
        mode        TYPE string,
        client      TYPE string,
        date        TYPE d,
        time        TYPE t,
        owner       TYPE string,
        owner_vb    TYPE string,
      END OF ty_s_lock.
    TYPES ty_t_lock TYPE STANDARD TABLE OF ty_s_lock WITH DEFAULT KEY.

    " calls a lock module by name: result = it succeeded. subrc: 0, 1 for
    " FOREIGN_LOCK of an ENQUEUE_ module, 4 for any other exception it
    " raised, 99 when the call itself failed (no such module, a parameter
    " it does not have). Each value is typed like the module's parameter
    " (a STRING for a VBAK-VBELN parameter is a CALL_FUNCTION_CONFLICT_TYPE).
    " ABAP Cloud: the lock object behind the name through
    " CL_ABAP_LOCK_OBJECT_FACTORY, ENQUEUE or DEQUEUE with the values as
    " parameters - CX_ABAP_FOREIGN_LOCK is subrc 1
    "! Calls an ENQUEUE_ / DEQUEUE_ module by name with its parameters; subrc, message and the lock owner come back.
    "! Never raises: every failure comes back in subrc and message. The
    "! name is not checked - on-premise any function module of that name
    "! is called, so a name from outside goes through lock_check_function
    "! first. A value is converted to the type of the parameter of the
    "! module.
    "! @parameter val     | the name of the ENQUEUE_ or DEQUEUE_ module, upper or lower case, with its namespace where it has one
    "! @parameter t_param | the parameters of the module by name and value: the key fields, also MODE_table, _SCOPE, _WAIT; names in any case
    "! @parameter subrc   | 0 done, 1 another user holds the lock, 4 another exception of the module, 99 the call itself failed
    "! @parameter result  | abap_true when subrc is 0
    "! @parameter message | empty on success; else the module name and the reason - locked by the user, the message of the module or the exception
    "! @parameter owner   | the user holding the lock when subrc is 1; empty for every other outcome
    CLASS-METHODS lock_call_function
      IMPORTING
        val     TYPE clike
        t_param TYPE ty_t_lock_param OPTIONAL
      EXPORTING
        subrc   TYPE i
        result  TYPE abap_bool
        message TYPE string
        owner   TYPE string.

    "! abap_true when val names the ENQUEUE_ or DEQUEUE_ module of an active
    "! lock object (DD25L, aggregate type E) - namespaced names included
    "! (`/ABC/ENQUEUE_EZOBJ`). A caller that takes the name from a request
    "! checks it here before it calls the module. ABAP Cloud: the lock
    "! object API knows the object.
    CLASS-METHODS lock_check_function
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    TYPES:
      BEGIN OF ty_s_lock_object,
        "! the lock object (DD25L-VIEWNAME), ENQUEUE_<name> its module
        name    TYPE string,
        tabname TYPE string,
      END OF ty_s_lock_object.
    TYPES ty_t_lock_object TYPE STANDARD TABLE OF ty_s_lock_object WITH DEFAULT KEY.

    "! The active lock objects with their tables (DD25L, DD26S), one row per
    "! table, sorted by name. t_name selects the lock objects as a
    "! select-option. max_rows 0 reads all. Not on ABAP Cloud.
    CLASS-METHODS lock_get_objects
      IMPORTING
        t_name        TYPE ty_t_range OPTIONAL
        max_rows      TYPE i DEFAULT 500
      RETURNING
        VALUE(result) TYPE ty_t_lock_object.

    CLASS-METHODS lock_get_dequeue_by_enqueue
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS lock_read
      IMPORTING
        lock_object   TYPE clike OPTIONAL
        !user         TYPE clike OPTIONAL
        client        TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_lock.

    CLASS-METHODS lock_delete_entries
      IMPORTING
        t_lock        TYPE ty_t_lock
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! AUTHORITY-CHECK of one field and the activity. activity initial
    "! checks the field alone - for an object without ACTVT (S_ADMI_FCD,
    "! S_TCODE), where naming ACTVT would always fail.
    CLASS-METHODS auth_check
      IMPORTING
        object        TYPE clike
        field         TYPE clike
        !value        TYPE clike
        activity      TYPE clike DEFAULT '03'
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The text of a message with its variables. langu: the language of
    "! the text on-premise (read from T100); on ABAP Cloud the text is the
    "! one of the logon language whatever langu says. A message that has
    "! no text comes back as `ID NO: v1 v2 v3 v4`.
    CLASS-METHODS text_get
      IMPORTING
        msgid         TYPE clike
        msgno         TYPE clike
        v1            TYPE clike OPTIONAL
        v2            TYPE clike OPTIONAL
        v3            TYPE clike OPTIONAL
        v4            TYPE clike OPTIONAL
        langu         TYPE clike DEFAULT sy-langu
      RETURNING
        VALUE(result) TYPE string.

    TYPES:
      BEGIN OF ty_s_client,
        client TYPE string,
        text   TYPE string,
      END OF ty_s_client.
    TYPES ty_t_client TYPE STANDARD TABLE OF ty_s_client WITH DEFAULT KEY.

    "! The clients of the system (T000) with their names. ABAP Cloud has one
    "! client to a tenant: the current one, without a name.
    CLASS-METHODS sys_get_clients
      RETURNING
        VALUE(result) TYPE ty_t_client.

    TYPES:
      BEGIN OF ty_s_user,
        name      TYPE string,
        full_name TYPE string,
      END OF ty_s_user.
    TYPES ty_t_user TYPE STANDARD TABLE OF ty_s_user WITH DEFAULT KEY.

    "! Users of the client (USR02) with their full names (USER_ADDR), sorted
    "! by name. t_name selects them as a select-option; only_valid leaves out
    "! locked users and those outside their validity. max_rows 0 reads all.
    "! Not on ABAP Cloud.
    CLASS-METHODS user_get_list
      IMPORTING
        t_name        TYPE ty_t_range OPTIONAL
        only_valid    TYPE abap_bool DEFAULT abap_true
        max_rows      TYPE i DEFAULT 200
      RETURNING
        VALUE(result) TYPE ty_t_user.

    "! Raises a background event (SM64), which starts the jobs waiting for
    "! it. param: the event parameter. Not on ABAP Cloud.
    CLASS-METHODS job_event_raise
      IMPORTING
        eventid TYPE clike
        param   TYPE clike OPTIONAL.

    " a float, which a JSON writer never quotes (it IS a double, see
    " rtti_check_wide_number)
    CLASS-DATA cv_typedescr_typekind_float   TYPE c LENGTH 1 READ-ONLY.

    "! Converts an ISO language code (EN) to the SAP language key (E).
    "! Never raises: the result is empty for a code that is neither in
    "! the built-in list nor in T002 (I_Language on ABAP Cloud), and when
    "! the table cannot be read.
    "! @parameter val    | the two-letter ISO code, upper or lower case; blanks around it are ignored
    "! @parameter result | the internal one-character language key; empty when the code is not known
    CLASS-METHODS lang_iso_to_sap
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

    CLASS-METHODS msg_get_internal
      IMPORTING
        val           TYPE any
        " the RAP-shape check of a structure is a property of its TYPE - a
        " table decides it once for its rows (msg_get_internal_tab) and hands
        " the answer down, instead of asking for every row
        iv_check_rap  TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS msg_get_by_oref
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS check_is_rap_struct
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    CLASS-METHODS msg_get_rap
      IMPORTING
        val           TYPE any
        entity_name   TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS msg_get_rap_row
      IMPORTING
        val         TYPE any
        entity_name TYPE string OPTIONAL
      EXPORTING
        messages    TYPE ty_t_msg
        is_row      TYPE abap_bool.

    CLASS-METHODS msg_get_rap_element
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_state_area
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_action
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_pid
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_cid
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_tky
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_flatten
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS get_comp_str
      IMPORTING
        val           TYPE any
        comp          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS scan_flag_prefix
      IMPORTING
        val           TYPE any
        prefix        TYPE clike
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS msg_get_rap_meta
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    CLASS-METHODS msg_get_rap_fail_text
      IMPORTING
        cause         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    " The base value of an IF_ABAP_BEHV=>T_FAIL_CAUSE value, from its name;
    " -1 for a name this release does not know.
    CLASS-METHODS msg_get_rap_cause_value
      IMPORTING
        name          TYPE clike
      RETURNING
        VALUE(result) TYPE i.

  PRIVATE SECTION.

    " a function module parameter as RFC_GET_FUNCTION_INTERFACE describes it
    TYPES:
      BEGIN OF ty_s_fm_param,
        " I importing, E exporting, C changing, T tables, X exception
        paramclass TYPE string,
        parameter  TYPE string,
        typename   TYPE string,
        optional   TYPE abap_bool,
        " a built-in type without a DDIC name: its ABAP type id, internal
        " length in bytes and decimals (RFC_FUNINT-EXID, -INTLENGTH,
        " -DECIMALS)
        exid       TYPE string,
        intlength  TYPE i,
        decimals   TYPE i,
      END OF ty_s_fm_param.
    TYPES ty_t_fm_param TYPE STANDARD TABLE OF ty_s_fm_param WITH DEFAULT KEY.

    " raises "<method>: not available on ABAP Cloud" there
    CLASS-METHODS x_raise_on_cloud
      IMPORTING
        method TYPE clike.

    CLASS-METHODS sys_fm_get_interface
      IMPORTING
        function      TYPE clike
        destination   TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_fm_param.

    " a data object of the type of one function module parameter
    CLASS-METHODS sys_fm_create_param
      IMPORTING
        param         TYPE ty_s_fm_param
      RETURNING
        VALUE(result) TYPE REF TO data.

    " CALL FUNCTION with parameter and exception table, via RFC when
    " destination is given - returns sy-subrc

    TYPES:
      BEGIN OF ty_s_attri_cache,
        absolute_name TYPE string,
        o_struct      TYPE REF TO cl_abap_structdescr,
        t_attri       TYPE cl_abap_structdescr=>component_table,
      END OF ty_s_attri_cache.

    CLASS-DATA mt_attri_cache TYPE HASHED TABLE OF ty_s_attri_cache WITH UNIQUE KEY absolute_name.

    CLASS-METHODS filter_get_sql_cond_by_range
      IMPORTING
        fieldname     TYPE clike
        range         TYPE ty_s_range
      RETURNING
        VALUE(result) TYPE string.

    CLASS-DATA gv_check_cloud TYPE abap_bool.
    " the user CX_ABAP_FOREIGN_LOCK named at the last failed enqueue (ABAP
    " Cloud) - lock_get_owner answers with it there
    CLASS-DATA gv_lock_owner TYPE string.
    CLASS-DATA gv_check_cloud_cached TYPE abap_bool.

    " Guards uuid_get_c32 against re-entering itself through the exception it
    " raises (z2ui5_cx_lock_error reads a uuid for its full report).
    CLASS-DATA gv_uuid_failed TYPE abap_bool.

    " A member of an object - or, without obj, a static member of the class
    " class_name - reached dynamically, as XCO and the cloud mail API need
    " it: the method or attribute name, found on the class itself or on one
    " of the interfaces it implements (IF_...~NAME) - a dynamic call by the
    " bare name of an interface method only works where the class declares
    " an alias. result: a reference to the RETURNING value of the method,
    " or to the attribute. arg: the value of the importing parameter
    " arg_name - without arg_name of the first mandatory one not in
    " t_param, so its name need not be known - converted to its type (a
    " table line by line: object references cast, structures by their
    " component names). t_param: further parameters, passed as they are. A
    " member the object does not have raises z2ui5_cx_lock_error.
    CLASS-METHODS dyn_call
      IMPORTING
        obj           TYPE REF TO object OPTIONAL
        class_name    TYPE clike OPTIONAL
        name          TYPE clike
        arg           TYPE any OPTIONAL
        arg_name      TYPE clike OPTIONAL
        t_param       TYPE abap_parmbind_tab OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO data.

    " a new value of the type of a parameter, converted from val: a
    " reference cast, a structure by its component names, a table line by
    " line - a reference to val itself where the type is generic
    CLASS-METHODS dyn_value
      IMPORTING
        !type         TYPE REF TO cl_abap_datadescr
        val           TYPE any
      RETURNING
        VALUE(result) TYPE REF TO data.

    " dyn_call for a member that is an object: the object
    CLASS-METHODS dyn_call_obj
      IMPORTING
        obj           TYPE REF TO object OPTIONAL
        class_name    TYPE clike OPTIONAL
        name          TYPE clike
        arg           TYPE any OPTIONAL
        arg_name      TYPE clike OPTIONAL
        t_param       TYPE abap_parmbind_tab OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO object.

    CLASS-METHODS check_msg_container
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the public attributes of an object that carry a message part (TEXT,
    "! TYPE, MSGV1 ...), mapped over is_msg - see msg_map
    CLASS-METHODS msg_get_by_oref_attri
      IMPORTING
        io_obj        TYPE REF TO object
        is_msg        TYPE ty_s_msg
      RETURNING
        VALUE(result) TYPE ty_s_msg.

    "! the rows of a table, the RAP shape decided on the first structured row
    CLASS-METHODS msg_get_internal_tab
      IMPORTING
        it_tab        TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    " The option that selects the complement: EQ <-> NE, LT <-> GE, LE <-> GT,
    " CP <-> NP, BT <-> NB. Any other option comes back as it is.
    CLASS-METHODS filter_option_negate
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " A value as an Open SQL character literal for a dynamic WHERE: in
    " single quotes, a quote inside doubled.
    CLASS-METHODS filter_sql_quote
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " SAP language key : ISO 639-1 code of the common languages, read by
    " lang_sap_to_iso and lang_iso_to_sap before T002 is asked. The SAP key
    " is case-sensitive - lower-case keys are other languages (c Catalan,
    " i Indonesian, ...) and must never be upper-cased onto this list
    CONSTANTS cv_lang_map TYPE string VALUE `0:sr;1:zh;2:th;3:ko;4:ro;5:sl;6:hr;7:ms;8:uk;9:et;A:ar;B:he;C:cs;D:de;E:en;F:fr;G:el;H:hu;I:it;J:ja;K:da;L:pl;M:zf;N:nl;O:no;P:pt;Q:sk;R:ru;S:es;T:tr;U:fi;V:sv;W:bg;X:lt;Y:lv`.

    CLASS-METHODS sys_langu
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.

CLASS /z2ui5/cl_lock_context IMPLEMENTATION.

  METHOD class_constructor.

    cv_char_util_newline        = cl_abap_char_utilities=>newline.
    cv_char_util_cr_lf          = cl_abap_char_utilities=>cr_lf.
    cv_char_util_horizontal_tab = cl_abap_char_utilities=>horizontal_tab.
    cv_char_util_charsize       = cl_abap_char_utilities=>charsize.
    cv_format_e_xml_attr        = cl_abap_format=>e_xml_attr.

    cv_typedescr_typekind_table      = cl_abap_typedescr=>typekind_table.
    cv_typedescr_typekind_dref       = cl_abap_typedescr=>typekind_dref.
    cv_typedescr_typekind_oref       = cl_abap_typedescr=>typekind_oref.
    cv_typedescr_typekind_struct1    = cl_abap_typedescr=>typekind_struct1.
    cv_typedescr_typekind_struct2    = cl_abap_typedescr=>typekind_struct2.
    cv_typedescr_typekind_date       = cl_abap_typedescr=>typekind_date.
    cv_typedescr_typekind_time       = cl_abap_typedescr=>typekind_time.
    cv_typedescr_typekind_packed     = cl_abap_typedescr=>typekind_packed.
    cv_typedescr_typekind_float      = cl_abap_typedescr=>typekind_float.
    cv_typedescr_typekind_char       = cl_abap_typedescr=>typekind_char.
    cv_typedescr_typekind_num        = cl_abap_typedescr=>typekind_num.
    cv_typedescr_typekind_string     = cl_abap_typedescr=>typekind_string.
    cv_typedescr_typekind_hex        = cl_abap_typedescr=>typekind_hex.
    cv_typedescr_typekind_xstring    = cl_abap_typedescr=>typekind_xstring.
    cv_typedescr_kind_struct         = cl_abap_typedescr=>kind_struct.
    cv_typedescr_kind_elem           = cl_abap_typedescr=>kind_elem.
    cv_typedescr_kind_ref            = cl_abap_typedescr=>kind_ref.
    cv_objectdescr_public            = cl_abap_objectdescr=>public.

  ENDMETHOD.

  METHOD c_trim.
      DATA lv_before LIKE result.

    result = val.
    " spaces and tabs alternate at either end (`\t \tx`) - one pass of each
    " leaves the inner layer standing, so strip until nothing changes. No
    " fixed number of passes: ten left the eleventh layer of a padded value
    " standing. Every pass that changes something shortens the string, so
    " the loop ends
    DO.
      lv_before = result.
      result = shift_left( shift_right( result ) ).
      result = shift_right( val = result
                            sub = cv_char_util_horizontal_tab ).
      result = shift_left( val = result
                           sub = cv_char_util_horizontal_tab ).
      IF result = lv_before.
        EXIT.
      ENDIF.
    ENDDO.

  ENDMETHOD.

  METHOD c_trim_upper.

    result = to_upper( c_trim( val ) ).

  ENDMETHOD.

  METHOD rtti_describe_by_name.

    " TYPE_NOT_FOUND is a classic exception: called functionally, an unknown
    " name ends the program - no CATCH sees it
    cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = to_upper( val )
                                         RECEIVING  p_descr_ref    = result
                                         EXCEPTIONS type_not_found = 1
                                                    OTHERS         = 2 ).
    IF sy-subrc <> 0 OR result IS NOT BOUND.
      RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
        EXPORTING
          val = |Type { val } not found|.
    ENDIF.

  ENDMETHOD.

  METHOD rtti_get_classname_by_ref.

    " an unbound reference has no class - answer with an empty name instead
    " of letting the RTTI call fail. Callers ask this while rendering (error
    " context, response header), where a half-built object graph is normal
    IF val IS NOT BOUND.
      RETURN.
    ENDIF.

    result = substring_after( val = cl_abap_classdescr=>get_class_name( val )
                              sub = `\CLASS=` ).

  ENDMETHOD.

  METHOD rtti_get_type_kind.

    result = cl_abap_datadescr=>get_data_type_kind( val ).

  ENDMETHOD.

  METHOD rtti_get_t_attri_by_include.

    " `type` IS the include's descriptor - the component the caller took it
    " from (as_include = abap_true) carries the structure descriptor, and
    " RTTI descriptors are singletons. It used to be re-described by name,
    " an RTTI lookup per include on the binding path that could only hand
    " back the object already in hand - or fail for a local include type
    " whose absolute name does not resolve, where the direct cast cannot
    DATA sdescr TYPE REF TO cl_abap_structdescr.
        DATA lx_cast TYPE REF TO cx_sy_move_cast_error.
    TRY.
        sdescr ?= type.
      CATCH cx_sy_move_cast_error INTO lx_cast.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val      = |Include type '{ type->absolute_name }' is not a structure|
            previous = lx_cast.
    ENDTRY.
    result = expand_components( val   = sdescr->get_components( )
                                depth = depth ).

  ENDMETHOD.

  METHOD expand_components.
    DATA temp1 LIKE LINE OF val.
    DATA lr_comp LIKE REF TO temp1.
        DATA lt_include TYPE abap_component_tab.
          DATA temp2 LIKE LINE OF lt_include.
          DATA lr_include LIKE REF TO temp2.

    " see the declaration: bounded so a cyclic include chain surfaces as a
    " readable error instead of a stack-overflow dump. 16 nested include
    " levels is far beyond any real DDIC structure
    IF depth > 16.
      RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
        EXPORTING
          val = `RTTI_INCLUDE_RECURSION - include expansion exceeded 16 levels (cyclic include?)`.
    ENDIF.

    LOOP AT val REFERENCE INTO lr_comp.
      IF lr_comp->as_include = abap_true.
        " INCLUDE ... RENAMING WITH SUFFIX: the structure's components are
        " named <component><suffix>, and every nested level adds its own -
        " the bare include names do not exist on the structure, so a
        " binding path or ASSIGN COMPONENT built from them fails
        lt_include = rtti_get_t_attri_by_include( type  = lr_comp->type
                                                        depth = depth + 1 ).
        IF lr_comp->suffix IS NOT INITIAL.
          LOOP AT lt_include REFERENCE INTO lr_include.
            lr_include->name = lr_include->name && lr_comp->suffix.
          ENDLOOP.
        ENDIF.
        INSERT LINES OF lt_include INTO TABLE result.
      ELSE.
        INSERT lr_comp->* INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD rtti_get_t_attri_by_oref.

    DATA lo_descr TYPE REF TO cl_abap_typedescr.
    DATA temp3 TYPE REF TO cl_abap_classdescr.

    " describe_by_object_ref raises the classic exception REFERENCE_IS_INITIAL
    " for an initial reference - called functionally that is a runtime error no
    " CATCH reaches
    cl_abap_objectdescr=>describe_by_object_ref( EXPORTING  p_object_ref         = val
                                                 RECEIVING p_descr_ref           = lo_descr
                                                 EXCEPTIONS reference_is_initial = 1
                                                            OTHERS               = 2 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
        EXPORTING
          val = `RTTI_REFERENCE_IS_INITIAL`.
    ENDIF.
    temp3 ?= lo_descr.
    result = temp3->attributes.

  ENDMETHOD.

  METHOD rtti_get_t_attri_by_any.

    DATA lo_struct        TYPE REF TO cl_abap_structdescr.
    DATA lo_type          TYPE REF TO cl_abap_typedescr.
    " declared, not CONV string( ) - see error_get_attributes
    DATA lv_absolute_name TYPE string.
            DATA temp4 TYPE REF TO cl_abap_structdescr.
            DATA temp5 TYPE REF TO cl_abap_structdescr.
            DATA temp1 TYPE REF TO cl_abap_tabledescr.
        DATA lx_cast TYPE REF TO cx_sy_move_cast_error.
    FIELD-SYMBOLS <ls_attri_cache> TYPE /z2ui5/cl_lock_context=>ty_s_attri_cache.
      DATA temp6 TYPE /z2ui5/cl_lock_context=>ty_s_attri_cache.

    " describe_by_data never fails for a data object, and the reference case
    " is the one branch. The fallback chain that used to sit here - a second
    " describe_by_data_ref, then describe_by_name( val ) - could rescue no
    " input: the first only re-raised what the branch above had raised, and
    " a data object is no type name
    lo_type = cl_abap_typedescr=>describe_by_data( val ).
    IF lo_type->kind = cl_abap_typedescr=>kind_ref.
      " REFERENCE_IS_INITIAL - see rtti_get_t_attri_by_oref
      cl_abap_typedescr=>describe_by_data_ref( EXPORTING  p_data_ref           = val
                                               RECEIVING p_descr_ref           = lo_type
                                               EXCEPTIONS reference_is_initial = 1
                                                          OTHERS               = 2 ).
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val = `RTTI_REFERENCE_IS_INITIAL`.
      ENDIF.
    ENDIF.

    " a scalar, a table of scalars and a reference to one have no
    " components: the failing cast leaves as the exception of this catalog,
    " not as CX_SY_MOVE_CAST_ERROR
    TRY.
        CASE lo_type->kind.
          WHEN cl_abap_typedescr=>kind_struct.
            temp4 ?= lo_type.
            lo_struct = temp4.
          WHEN cl_abap_typedescr=>kind_table.
            temp1 ?= lo_type.
            temp5 ?= temp1->get_table_line_type( ).
            lo_struct = temp5.
          WHEN OTHERS.
            lo_struct ?= lo_type.
        ENDCASE.
      CATCH cx_sy_move_cast_error INTO lx_cast.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val      = `RTTI_GET_T_ATTRI_BY_ANY: val is no structure and no table of structures`
            previous = lx_cast.
    ENDTRY.

    " descriptor instances are singletons per type, so the identity check
    " guards against absolute names reused by other (local/anonymous) types
    lv_absolute_name = lo_struct->absolute_name.
    READ TABLE mt_attri_cache WITH KEY absolute_name = lv_absolute_name ASSIGNING <ls_attri_cache>.
    IF <ls_attri_cache> IS ASSIGNED AND <ls_attri_cache>-o_struct = lo_struct.
      result = <ls_attri_cache>-t_attri.
      RETURN.
    ENDIF.

    result = expand_components( lo_struct->get_components( ) ).

    IF <ls_attri_cache> IS ASSIGNED.
      <ls_attri_cache>-o_struct = lo_struct.
      <ls_attri_cache>-t_attri  = result.
    ELSE.
      CLEAR temp6.
      temp6-absolute_name = lv_absolute_name.
      temp6-o_struct = lo_struct.
      temp6-t_attri = result.
      INSERT temp6 INTO TABLE mt_attri_cache.
    ENDIF.

  ENDMETHOD.

  METHOD filter_get_sql_where.

    DATA ls_filter LIKE LINE OF val.
      DATA lv_include TYPE string.
      DATA lv_exclude TYPE string.
      DATA ls_range LIKE LINE OF ls_filter-t_range.
        DATA lv_cond TYPE string.
          DATA temp7 TYPE string.
          DATA temp8 TYPE string.
      DATA temp9 TYPE string.
      DATA lv_field_where LIKE temp9.
    LOOP AT val INTO ls_filter.

      IF ls_filter-t_range IS INITIAL.
        CONTINUE.
      ENDIF.

      " the select-options are bound to the view, so the name comes back from
      " the browser - only a plain field name goes into the WHERE clause, never
      " a condition or a subquery on another table
      " a character set instead of a regex: PCRE is not on 7.02, POSIX not
      " on ABAP Cloud
      IF ls_filter-name IS INITIAL
          OR ls_filter-name CN `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_/`.
        CONTINUE.
      ENDIF.

      " select-option semantics: a row matches one of the including ranges
      " and none of the excluding ones. An excluding range arrives here
      " already negated (filter_get_sql_cond_by_range), so the includes are
      " joined with OR and the excludes with AND - OR-ing them too let
      " every row through that missed a single exclude
      lv_include = ``.
      lv_exclude = ``.
      LOOP AT ls_filter-t_range INTO ls_range.
        lv_cond = filter_get_sql_cond_by_range( fieldname = ls_filter-name
                                                      range     = ls_range ).
        IF lv_cond IS INITIAL.
          CONTINUE.
        ENDIF.
        " a NULL is no empty value in SQL: A = '' misses the rows a join or a
        " field added later left without one. An excluding row needs nothing -
        " A <> '' is not true for a NULL either
        IF with_null = abap_true
            AND to_upper( ls_range-sign ) <> `E`
            AND ( to_upper( ls_range-option ) = `EQ` OR ls_range-option IS INITIAL )
            AND ls_range-low IS INITIAL.
          lv_cond = |( { lv_cond } OR { ls_filter-name } IS NULL )|.
        ENDIF.
        IF to_upper( ls_range-sign ) = `E`.
          IF lv_exclude IS INITIAL.
            temp7 = lv_cond.
          ELSE.
            temp7 = |{ lv_exclude } AND { lv_cond }|.
          ENDIF.
          lv_exclude = temp7.
        ELSE.
          IF lv_include IS INITIAL.
            temp8 = lv_cond.
          ELSE.
            temp8 = |{ lv_include } OR { lv_cond }|.
          ENDIF.
          lv_include = temp8.
        ENDIF.
      ENDLOOP.

      IF lv_include IS NOT INITIAL AND lv_exclude IS NOT INITIAL.
        temp9 = |( { lv_include } ) AND { lv_exclude }|.
      ELSEIF lv_include IS NOT INITIAL.
        temp9 = lv_include.
      ELSE.
        temp9 = lv_exclude.
      ENDIF.
      lv_field_where = temp9.

      IF lv_field_where IS INITIAL.
        CONTINUE.
      ENDIF.

      IF result IS INITIAL.
        result = |( { lv_field_where } )|.
      ELSE.
        result = |{ result } AND ( { lv_field_where } )|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD filter_get_sql_cond_by_range.

    DATA lv_low TYPE string.
    DATA lv_high TYPE string.
    DATA lv_option TYPE string.
    DATA lv_like TYPE string.
    DATA lv_pos TYPE i.
    DATA lv_len TYPE i.
      DATA lv_char TYPE string.
    lv_low = replace( val  = range-low
                            sub  = `'`
                            with = `''`
                            occ  = 0 ).
    lv_high = replace( val  = range-high
                             sub  = `'`
                             with = `''`
                             occ  = 0 ).
    " a row appended with sign and low only, or one with `eq`: the token
    " list and range_check read both as EQ, here the row fell out of the
    " WHERE and the SELECT answered with rows the filter does not allow
    lv_option = to_upper( range-option ).
    IF lv_option IS INITIAL.
      lv_option = `EQ`.
    ENDIF.

    IF to_upper( range-sign ) = `E`.
      lv_option = filter_option_negate( lv_option ).
    ENDIF.

    " CP: * and + are the wildcards and # makes the next character a plain
    " one (`#*` is a star), as in an IN range. A _ or % the user typed is a
    " plain character, so it is escaped for LIKE
    lv_like = ``.
    lv_pos = 0.
    lv_len = strlen( lv_low ).
    WHILE lv_pos < lv_len.
      lv_char = substring( val = lv_low
                                 off = lv_pos
                                 len = 1 ).
      IF lv_char = `#` AND lv_pos + 1 < lv_len.
        lv_pos = lv_pos + 1.
        lv_char = substring( val = lv_low
                             off = lv_pos
                             len = 1 ).
        IF lv_char CA `#%_`.
          lv_like = lv_like && `#` && lv_char.
        ELSE.
          lv_like = lv_like && lv_char.
        ENDIF.
      ELSEIF lv_char = `*`.
        lv_like = lv_like && `%`.
      ELSEIF lv_char = `+`.
        lv_like = lv_like && `_`.
      ELSEIF lv_char CA `#%_`.
        lv_like = lv_like && `#` && lv_char.
      ELSE.
        lv_like = lv_like && lv_char.
      ENDIF.
      lv_pos = lv_pos + 1.
    ENDWHILE.

    CASE lv_option.
      WHEN `EQ`.
        result = |{ fieldname } = '{ lv_low }'|.
      WHEN `NE`.
        result = |{ fieldname } <> '{ lv_low }'|.
      WHEN `LT`.
        result = |{ fieldname } < '{ lv_low }'|.
      WHEN `LE`.
        result = |{ fieldname } <= '{ lv_low }'|.
      WHEN `GT`.
        result = |{ fieldname } > '{ lv_low }'|.
      WHEN `GE`.
        result = |{ fieldname } >= '{ lv_low }'|.
      WHEN `CP`.
        result = |{ fieldname } LIKE '{ lv_like }' ESCAPE '#'|.
      WHEN `NP`.
        result = |{ fieldname } NOT LIKE '{ lv_like }' ESCAPE '#'|.
      WHEN `BT`.
        result = |{ fieldname } BETWEEN '{ lv_low }' AND '{ lv_high }'|.
      WHEN `NB`.
        result = |{ fieldname } NOT BETWEEN '{ lv_low }' AND '{ lv_high }'|.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_get_t.

    result = msg_get_internal( val ).
    IF result IS INITIAL AND val2 IS NOT INITIAL.
      result = msg_get_internal( val2 ).
    ENDIF.

  ENDMETHOD.

  METHOD rtti_check_clike.

    CASE rtti_get_type_kind( val ).
      " typekind_clike/_csequence are generic kinds of formal parameters and
      " can never be returned for a concrete data object - list the concrete
      " character-like kinds (c, string, n, d, t) instead
      WHEN cl_abap_datadescr=>typekind_char OR
          cl_abap_datadescr=>typekind_string OR
          cl_abap_datadescr=>typekind_num OR
          cl_abap_datadescr=>typekind_date OR
          cl_abap_datadescr=>typekind_time.
        result = abap_true.
    ENDCASE.

  ENDMETHOD.

  METHOD rtti_check_printable.
    DATA lv_type_kind TYPE string.
    DATA temp1 TYPE xsdboolean.

    IF rtti_check_clike( val ) = abap_true.
      result = abap_true.
      RETURN.
    ENDIF.

    lv_type_kind = rtti_get_type_kind( val ).
    temp1 = boolc( lv_type_kind = cl_abap_datadescr=>typekind_hex
OR rtti_check_typekind_number( lv_type_kind ) = abap_true ).
    result = temp1.

  ENDMETHOD.

  METHOD error_get_source_position.

    " typed like the EXPORTING parameters of get_source_position (syrepid is
    " CHAR40) - they are passed by reference, so a string would not be
    " type-compatible here
    DATA lv_program TYPE c LENGTH 40.
    DATA lv_include TYPE c LENGTH 40.
    DATA lv_line    TYPE i.

    IF val IS NOT BOUND.
      RETURN.
    ENDIF.

    " open-abap - the transpiled JS runtime behind the node tests - implements
    " get_source_position by reading a field that only the RAISE statement
    " writes, and fails with a JS TypeError for every other exception (a
    " runtime-thrown one, or one built with NEW). That error is not an ABAP
    " exception, so the TRY below cannot intercept it and the caller would go
    " down instead of reporting the error it was diagnosing. sy-saprl is
    " `OPEN` on that runtime and a real release everywhere else.
    IF sy_get( )-saprl = `OPEN`.
      RETURN.
    ENDIF.

    TRY.
        val->get_source_position( IMPORTING program_name = lv_program
                                            include_name = lv_include
                                            source_line  = lv_line ).
      CATCH cx_root ##NO_HANDLER.
        " never let the diagnostic be the reason a caller fails
    ENDTRY.

    IF lv_program IS INITIAL AND lv_line IS INITIAL.
      RETURN.
    ENDIF.

    result = c_trim( lv_program ).
    " the include is the interesting part for a class (...CM001 = the method
    " that raised); repeating it when it equals the program adds nothing
    IF lv_include IS NOT INITIAL AND lv_include <> lv_program.
      result = |{ result } / { c_trim( lv_include ) }|.
    ENDIF.
    IF lv_line IS NOT INITIAL.
      result = |{ result } / line { lv_line }|.
    ENDIF.

  ENDMETHOD.

  METHOD error_get_attributes.

    " declared, NOT `DATA(lv_name) = CONV string( lr_attri->name )`: a CONV
    " that is the whole right-hand side of an assignment is "Redundant
    " conversion for type STRING" in SLIN - the assignment converts by
    " itself. The variable stays a string on purpose: the RTTI name is a
    " CHAR field whose trailing blanks have no business in the rendered name
    DATA lv_name TYPE string.

    FIELD-SYMBOLS <comp> TYPE any.
        DATA lt_attri TYPE abap_attrdescr_tab.
    DATA temp10 LIKE LINE OF lt_attri.
    DATA lr_attri LIKE REF TO temp10.
      DATA temp11 TYPE /z2ui5/cl_lock_context=>ty_s_name_value.

    IF val IS NOT BOUND.
      RETURN.
    ENDIF.

    TRY.
        lt_attri = rtti_get_t_attri_by_oref( val ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    LOOP AT lt_attri REFERENCE INTO lr_attri "#EC CI_SORTSEQ
         WHERE visibility  = cv_objectdescr_public
           AND is_constant = abap_false
           AND is_class    = abap_false.

      CASE lr_attri->name.
          " rendered by the caller (PREVIOUS as the next chain entry,
          " KERNEL_ERRID as its own line) or without information value
        WHEN `PREVIOUS` OR `TEXTID` OR `IS_RESUMABLE` OR `KERNEL_ERRID`.
          CONTINUE.
      ENDCASE.

      lv_name = lr_attri->name.
      " UNASSIGN + IS ASSIGNED, not sy-subrc - see unassign_data for the
      " release behaviour (#1937). INSIDE A LOOP the stale-subrc reading is
      " not just "skipped one attribute": a failed ASSIGN leaves the symbol
      " on the PREVIOUS iteration's attribute, so a stale 0 renders that
      " value under this attribute's name - a wrong value in the error dump,
      " which is the one place a reader has nothing else to go by
      UNASSIGN <comp>.
      ASSIGN val->(lv_name) TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      IF rtti_check_printable( <comp> ) = abap_false OR <comp> IS INITIAL.
        CONTINUE.
      ENDIF.

      CLEAR temp11.
      temp11-n = lv_name.
      temp11-v = c_trim( |{ <comp> }| ).
      INSERT temp11 INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD c_starts_with.

    DATA temp12 TYPE string.
    DATA lv_val LIKE temp12.
    DATA temp13 TYPE string.
    DATA lv_prefix LIKE temp13.
    DATA lv_len TYPE i.
    DATA temp2 TYPE xsdboolean.
    temp12 = val.
    lv_val = temp12.
    temp13 = prefix.
    lv_prefix = temp13.
    lv_len = strlen( lv_prefix ).

    IF strlen( lv_val ) < lv_len.
      result = abap_false.
      RETURN.
    ENDIF.

    temp2 = boolc( lv_val(lv_len) = lv_prefix ).
    result = temp2.

  ENDMETHOD.

  METHOD rtti_check_typekind_number.

    CASE val.
      WHEN cl_abap_typedescr=>typekind_int
          OR cl_abap_typedescr=>typekind_int1
          OR cl_abap_typedescr=>typekind_int2
          OR cl_abap_typedescr=>typekind_packed
          OR cl_abap_typedescr=>typekind_float
          OR cl_abap_typedescr=>typekind_decfloat16
          OR cl_abap_typedescr=>typekind_decfloat34
          OR `8`.
        result = abap_true.
    ENDCASE.

  ENDMETHOD.

  METHOD check_abap_cloud.

    IF gv_check_cloud_cached = abap_true.
      result = gv_check_cloud.
      RETURN.
    ENDIF.

    TRY.
        cl_abap_typedescr=>describe_by_name( `T100` ).
        gv_check_cloud = abap_false.
      CATCH cx_root.
        gv_check_cloud = abap_true.
    ENDTRY.
    gv_check_cloud_cached = abap_true.
    result = gv_check_cloud.

  ENDMETHOD.

  METHOD sy_get.

    result-datum = sy-datum.
    result-uzeit = sy-uzeit.
    result-uname = sy-uname.
    result-sysid = sy-sysid.
    result-saprl = sy-saprl.

  ENDMETHOD.

  METHOD uuid_get_c32.
    DATA lv_uuid      TYPE c LENGTH 32.
    DATA lv_classname TYPE string.
    DATA lv_fm        TYPE string.
        DATA lx_uuid TYPE REF TO cx_root.

    TRY.

        TRY.

            lv_classname = `CL_SYSTEM_UUID`.
            CALL METHOD (lv_classname)=>if_system_uuid_static~create_uuid_c32
              RECEIVING
                uuid = lv_uuid.

          CATCH cx_root.

            lv_fm = `GUID_CREATE`.
            " error_message: a message the module sends would otherwise end
            " the request, which no CATCH reaches
            CALL FUNCTION lv_fm
              IMPORTING
                ev_guid_32    = lv_uuid
              EXCEPTIONS
                error_message = 1
                OTHERS        = 2.
            IF sy-subrc <> 0.
              RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
                EXPORTING
                  val = `GUID_CREATE_FAILED`.
            ENDIF.

        ENDTRY.

        result = lv_uuid.

      CATCH cx_root INTO lx_uuid.
        " both UUID mechanisms failed - raise the framework exception so the
        " consumer's single top-level catch can turn it into a handled error.
        " ASSERT would raise the uncatchable ASSERTION_FAILED and bypass that
        " catch (short dump instead of a handled error response).
        " z2ui5_cx_lock_error reads a uuid when it renders its full report,
        " so a renderer running while the raise below is on its way would
        " re-enter this method. gv_uuid_failed makes that nested call return an
        " empty UUID instead of raising again.
        IF gv_uuid_failed = abap_true.
          RETURN.
        ENDIF.
        gv_uuid_failed = abap_true.
        TRY.
            RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
              EXPORTING
                val = lx_uuid.
          CLEANUP.
            CLEAR gv_uuid_failed.
        ENDTRY.
    ENDTRY.
  ENDMETHOD.

  METHOD context_get_sy.

    MOVE-CORRESPONDING sy TO result.

  ENDMETHOD.

  METHOD msg_get_internal.
        FIELD-SYMBOLS <tab> TYPE ANY TABLE.
        DATA lt_attri TYPE abap_component_tab.
        DATA temp14 TYPE ty_s_msg.
        DATA ls_result LIKE temp14.
        DATA temp15 LIKE LINE OF lt_attri.
        DATA ls_attri LIKE REF TO temp15.
          FIELD-SYMBOLS <comp> TYPE any.
          DATA temp16 TYPE /z2ui5/cl_lock_context=>ty_s_msg.

    CASE rtti_get_type_kind( val ).

      WHEN cl_abap_datadescr=>typekind_table.
        " guarded like data_render_tab and data_get_headline - handing an
        " UNASSIGNED symbol to the method below is a GETWA_NOT_ASSIGNED
        " dump. No messages then, which is what "nothing in here is a
        " message" means to the caller: it falls back to the data renderer
        ASSIGN val TO <tab>.
        IF <tab> IS NOT ASSIGNED.
          RETURN.
        ENDIF.
        result = msg_get_internal_tab( <tab> ).

      WHEN cl_abap_datadescr=>typekind_struct1 OR cl_abap_datadescr=>typekind_struct2.

        IF val IS INITIAL.
          RETURN.
        ENDIF.

        IF iv_check_rap = abap_true AND check_is_rap_struct( val ) = abap_true.
          result = msg_get_rap( val ).
          RETURN.
        ENDIF.

        lt_attri = rtti_get_t_attri_by_any( val ).

        CLEAR temp14.
        ls_result = temp14.
        LOOP AT lt_attri REFERENCE INTO ls_attri.
          ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO <comp>.
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.

          " only an ITEM that can HOLD messages is the envelope's payload -
          " a table, a structure or an object (the BALI item). A plain
          " ITEM field (a position number) became the whole message and
          " dropped the structure's other fields
          IF ls_attri->name = `ITEM` AND check_msg_container( <comp> ) = abap_true.
            result = msg_get_internal( <comp> ).
            RETURN.
          ENDIF.
          ls_result = msg_map( name = ls_attri->name
                               val  = <comp>
                               msg  = ls_result ).

        ENDLOOP.
        " a T100 message is a class AND a number. A component called ID
        " alone is the key column of any business row - built into a
        " message, it gave `I:0001:` (a missing class still answers a text)
        " and the data never reached the data renderer it was meant for
        IF ls_result-text IS INITIAL AND ls_result-id IS NOT INITIAL AND ls_result-no IS NOT INITIAL.
          ls_result-id = to_upper( ls_result-id ).
          MESSAGE ID ls_result-id TYPE `I` NUMBER ls_result-no
                  WITH ls_result-v1 ls_result-v2 ls_result-v3 ls_result-v4
                  INTO ls_result-text.
        ENDIF.
        INSERT ls_result INTO TABLE result.

      WHEN cl_abap_datadescr=>typekind_oref.
        " an unbound reference carries no message - guarded like the struct
        " and table branches guard theirs. Unguarded it fell through the
        " three handlers of msg_get_by_oref into a describe on the null
        " reference, and message_box_display( unbound ) ended in a 500
        " instead of the documented silence
        IF val IS NOT INITIAL.
          result = msg_get_by_oref( val ).
        ENDIF.

      WHEN OTHERS.

        " skip an empty character value like the struct branch does -
        " otherwise msg_get_t's val2 fallback can never take over and the
        " caller renders a message box with blank text
        IF rtti_check_clike( val ) IS NOT INITIAL AND val IS NOT INITIAL.
          CLEAR temp16.
          temp16-text = val.
          INSERT temp16 INTO TABLE result.
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_get_by_oref.
        DATA temp17 TYPE REF TO cx_root.
        DATA lx LIKE temp17.
        DATA temp18 TYPE /z2ui5/cl_lock_context=>ty_s_msg.
    DATA obj TYPE REF TO object.
    DATA lr_tab TYPE REF TO data.
    FIELD-SYMBOLS <tab> TYPE any.
    DATA temp19 TYPE /z2ui5/cl_lock_context=>ty_s_msg.

    " four shapes, tried in turn and each on its own level - the nested
    " TRY/CATCH pyramid this used to be carried the attribute mapping twice,
    " three CATCH blocks deep, one fix away from drifting. Every attempt
    " that fails falls through to the next; the last one cannot fail
    " quietly, it maps whatever public attributes the object has

    " 1. an exception: its text, and its public attributes over it
    TRY.
        temp17 ?= val.
        lx = temp17.
        CLEAR temp18.
        temp18-type = `E`.
        temp18-text = lx->get_text( ).
        INSERT msg_get_by_oref_attri( io_obj = lx
                                      is_msg = temp18 ) INTO TABLE result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    obj = val.

    " 2. an application log (IF_BALI_LOG)
    TRY.
        CREATE DATA lr_tab TYPE (`if_bali_log=>ty_item_table`).
        ASSIGN lr_tab->* TO <tab>.
        CALL METHOD obj->(`IF_BALI_LOG~GET_ALL_ITEMS`)
          RECEIVING
            item_table = <tab>.
        INSERT LINES OF msg_get_internal( <tab> ) INTO TABLE result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    " 3. a logger (ZIF_LOGGER)
    TRY.
        CREATE DATA lr_tab TYPE (`BAPIRETTAB`).
        ASSIGN lr_tab->* TO <tab>.
        CALL METHOD obj->(`ZIF_LOGGER~EXPORT_TO_TABLE`)
          RECEIVING
            rt_bapiret = <tab>.
        INSERT LINES OF msg_get_internal( <tab> ) INTO TABLE result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    " 4. any object: whatever public attributes carry a message part
    CLEAR temp19.
    INSERT msg_get_by_oref_attri( io_obj = obj
                                  is_msg = temp19 ) INTO TABLE result.

  ENDMETHOD.

  METHOD msg_map.

    result = msg.

    " The value is a component of an ARBITRARY structure: msg_get_internal
    " walks whatever an app hands to message_box_display( ) and maps every
    " component BY NAME. A business structure with a component that happens
    " to be called TEXT, ID, TYPE or V1 and is a TABLE, a nested structure
    " or a reference is not a message part - and the assignments below are
    " no class-based exception for it, they are a MOVE type conflict
    " (OBJECTS_MOVE_NOT_SUPPORTED on a system, "table, no header line" in
    " the transpiled runtime). So the box that was supposed to REPORT a
    " problem was the crash: nothing between here and the app's own main( )
    " catches it, and the roundtrip ended as a 500.
    " Decided BEFORE anything is assigned, which is the same rule
    " z2ui5_cl_ui5_srv_model=>delta_apply_field follows for the same reason
    " - a runtime error cannot be caught after the fact. A skipped component
    " simply is not a message part: the entry ends up without a text,
    " ui5_msg_box_format drops it, and the caller falls back to the DATA
    " renderer, which shows the whole structure including that component
    IF rtti_check_printable( val ) = abap_false.
      RETURN.
    ENDIF.

    CASE name.
      WHEN `ID` OR `MSGID` OR `ARBGB`.
        result-id = val.
      WHEN `NO` OR `NUMBER` OR `MSGNO` OR `TXTNR`.
        result-no = val.
      WHEN `MESSAGE` OR `TEXT`.
        result-text = val.
      WHEN `TYPE` OR `MSGTY` OR `M_SEVERITY`.
        result-type = val.
      WHEN `MESSAGE_V1` OR `MSGV1` OR `V1`.
        result-v1 = val.
      WHEN `MESSAGE_V2` OR `MSGV2` OR `V2`.
        result-v2 = val.
      WHEN `MESSAGE_V3` OR `MSGV3` OR `V3`.
        result-v3 = val.
      WHEN `MESSAGE_V4` OR `MSGV4` OR `V4`.
        result-v4 = val.
      WHEN `TIME_STMP`.
        " the one target that is not a string: a printable but non-numeric
        " value (`2026-09-16 10:00` in a char field of that name) converts
        " into the packed timestamp with CX_SY_CONVERSION_NO_NUMBER, which
        " is catchable where the MOVE conflict above is not - caught, and
        " the entry keeps no timestamp rather than costing the whole box
        TRY.
            result-timestampl = val.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
    ENDCASE.

  ENDMETHOD.

  METHOD check_is_rap_struct.

    DATA lt_attri TYPE abap_component_tab.
    DATA temp20 LIKE LINE OF lt_attri.
    DATA ls_attri LIKE REF TO temp20.
          DATA temp21 TYPE REF TO cl_abap_tabledescr.
          DATA lo_line TYPE REF TO cl_abap_datadescr.
          DATA temp22 TYPE REF TO cl_abap_structdescr.
          DATA lt_comps TYPE abap_component_tab.
          DATA temp23 LIKE LINE OF lt_comps.
          DATA ls_comp LIKE REF TO temp23.
    lt_attri = rtti_get_t_attri_by_any( val ).

    LOOP AT lt_attri REFERENCE INTO ls_attri.
      CASE ls_attri->name.
        WHEN `%MSG` OR `%FAIL` OR `%OTHER`.
          result = abap_true.
          RETURN.
      ENDCASE.
    ENDLOOP.

    LOOP AT lt_attri REFERENCE INTO ls_attri.
      " the component's descriptor is already in the attribute table - no
      " ASSIGN and no describe_by_data per component
      IF ls_attri->type->kind <> cl_abap_typedescr=>kind_table.
        CONTINUE.
      ENDIF.

      TRY.
          temp21 ?= ls_attri->type.
          lo_line = temp21->get_table_line_type( ).
          IF lo_line->kind <> cl_abap_typedescr=>kind_struct.
            CONTINUE.
          ENDIF.
          temp22 ?= lo_line.
          lt_comps = temp22->get_components( ).
          LOOP AT lt_comps REFERENCE INTO ls_comp.
            IF ls_comp->name = `%MSG` OR ls_comp->name = `%FAIL`.
              result = abap_true.
              RETURN.
            ENDIF.
          ENDLOOP.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_rap.

    DATA lv_kind TYPE string.
    DATA lv_is_row TYPE abap_bool.
    DATA lt_attri TYPE abap_component_tab.
    DATA temp24 LIKE LINE OF lt_attri.
    DATA ls_attri LIKE REF TO temp24.
      FIELD-SYMBOLS <tab> TYPE any.
      FIELD-SYMBOLS <ftab> TYPE ANY TABLE.
      DATA temp25 TYPE REF TO cl_abap_tabledescr.
      DATA lo_line TYPE REF TO cl_abap_datadescr.
      FIELD-SYMBOLS <row> TYPE ANY.
    lv_kind = rtti_get_type_kind( val ).
    IF lv_kind <> cl_abap_datadescr=>typekind_struct1
        AND lv_kind <> cl_abap_datadescr=>typekind_struct2.
      RETURN.
    ENDIF.

    msg_get_rap_row( EXPORTING val         = val
                               entity_name = entity_name
                     IMPORTING messages    = result
                               is_row      = lv_is_row ).
    IF lv_is_row = abap_true.
      RETURN.
    ENDIF.

    lt_attri = rtti_get_t_attri_by_any( val ).
    LOOP AT lt_attri REFERENCE INTO ls_attri.
      ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO <tab>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF rtti_get_type_kind( <tab> ) <> cl_abap_datadescr=>typekind_table.
        CONTINUE.
      ENDIF.

      " guarded like data_render_tab, msg_get_internal and
      " data_get_headline - and here the symbol is LOOP-CARRIED, so an
      " ASSIGN that fails leaves it on the PREVIOUS component's table and
      " the rows below would be read out of that one
      UNASSIGN <ftab>.
      ASSIGN <tab> TO <ftab>.
      IF <ftab> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.

      " the row kind is a property of the table TYPE - decided once per
      " table, not asked of every row (same idea as msg_get_internal_tab)
      temp25 ?= ls_attri->type.
      lo_line = temp25->get_table_line_type( ).
      LOOP AT <ftab> ASSIGNING <row>.
        IF lo_line->type_kind = cl_abap_datadescr=>typekind_oref.
          IF <row> IS NOT INITIAL.
            TRY.
                INSERT LINES OF msg_get_t( <row> ) INTO TABLE result.
              CATCH cx_root ##NO_HANDLER.
            ENDTRY.
          ENDIF.
        ELSE.
          INSERT LINES OF msg_get_rap( val         = <row>
                                       entity_name = ls_attri->name ) INTO TABLE result.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_rap_row.
    DATA lv_meta_built TYPE abap_bool.
    DATA lt_meta TYPE ty_t_name_value.
    FIELD-SYMBOLS <msg> TYPE any.
            DATA lt_one TYPE /z2ui5/cl_lock_context=>ty_t_msg.
            FIELD-SYMBOLS <m> LIKE LINE OF lt_one.
    FIELD-SYMBOLS <fail> TYPE any.
      FIELD-SYMBOLS <cause> TYPE any.
        DATA lv_cause TYPE i.
        DATA lv_text TYPE string.
        DATA temp26 TYPE /z2ui5/cl_lock_context=>ty_s_msg.
    CLEAR messages.
    is_row = abap_false.

    " the meta block is built LAZILY: msg_get_rap_meta walks the row's
    " components three times over (element/action/tky scans), and the
    " common row in a RAP response table carries neither a filled %MSG nor
    " a %FAIL - building the block up front threw that work away per row

    ASSIGN COMPONENT `%MSG` OF STRUCTURE val TO <msg>.
    IF sy-subrc = 0.
      is_row = abap_true.
      IF <msg> IS NOT INITIAL.
        lt_meta = msg_get_rap_meta( val ).
        lv_meta_built = abap_true.
        TRY.
            lt_one = msg_get_t( <msg> ).
            LOOP AT lt_one ASSIGNING <m>.
              <m>-t_meta = lt_meta.
            ENDLOOP.
            INSERT LINES OF lt_one INTO TABLE messages.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.
    ENDIF.

    ASSIGN COMPONENT `%FAIL` OF STRUCTURE val TO <fail>.
    IF sy-subrc = 0.
      is_row = abap_true.
      ASSIGN COMPONENT `CAUSE` OF STRUCTURE <fail> TO <cause>.
      IF sy-subrc = 0.
        IF lv_meta_built = abap_false.
          lt_meta = msg_get_rap_meta( val ).
        ENDIF.
        " %FAIL-CAUSE is the enumeration IF_ABAP_BEHV=>T_FAIL_CAUSE (base
        " type i). An enumerated value does not convert to i - a plain MOVE
        " is the runtime error UC_OBJECTS_NOT_CONVERTIBLE - so it is read by
        " its name (a string template writes the name) and mapped to the
        " base value. Type kind `k` is the enumeration (literal: the
        " constant typekind_enum does not exist on 7.02).
        IF cl_abap_typedescr=>describe_by_data( <cause> )->type_kind = `k`.
          lv_cause = msg_get_rap_cause_value( |{ <cause> }| ).
        ELSE.
          lv_cause = <cause>.
        ENDIF.
        lv_text = msg_get_rap_fail_text( lv_cause ).
        IF entity_name IS NOT INITIAL.
          lv_text = |{ entity_name }: { lv_text }|.
        ENDIF.
        CLEAR temp26.
        temp26-type = `E`.
        temp26-text = lv_text.
        temp26-t_meta = lt_meta.
        INSERT temp26 INTO TABLE messages.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD get_comp_str.

    " printable first, then the assignment: the component comes out of a
    " structure this class did not declare, and a table or a nested
    " structure into a string is a MOVE type conflict, not an exception -
    " see msg_map, which learnt it the expensive way.
    " One chained AND and not the nested IFs z2ui5_cl_ui5_handler=>
    " request_context_info argues for: abaplint's if_in_if refuses the
    " nesting here (nothing sits between the two tests), and the second
    " operand is safe on a failed ASSIGN either way - ABAP evaluates a
    " logical expression left to right and stops once the result is decided
    FIELD-SYMBOLS <comp> TYPE any.
    ASSIGN COMPONENT comp OF STRUCTURE val TO <comp>.
    IF sy-subrc = 0 AND rtti_check_printable( <comp> ) = abap_true.
      result = <comp>.
    ENDIF.

  ENDMETHOD.

  METHOD scan_flag_prefix.

    DATA lv_kind TYPE string.
    DATA temp27 TYPE string.
    DATA lv_prefix LIKE temp27.
    DATA lv_off TYPE i.
      FIELD-SYMBOLS <sub> TYPE any.
    DATA lv_len TYPE i.
    DATA lt_attri TYPE abap_component_tab.
    DATA temp28 LIKE LINE OF lt_attri.
    DATA ls_attri LIKE REF TO temp28.
      FIELD-SYMBOLS <flag> TYPE any.
    lv_kind = rtti_get_type_kind( val ).
    IF lv_kind <> cl_abap_datadescr=>typekind_struct1
        AND lv_kind <> cl_abap_datadescr=>typekind_struct2.
      RETURN.
    ENDIF.

    " a `-` in the prefix is a path, not part of a component name - no
    " component name can contain one: %ELEMENT-<field> and
    " %OP-%ACTION-<name> are components of the NESTED structures %ELEMENT
    " and %OP-%ACTION. Compared against the row's own component names, the
    " two RAP prefixes never matched, and no message ever carried its
    " element or action
    temp27 = prefix.
    lv_prefix = temp27.
    lv_off = find( val = lv_prefix
                         sub = `-` ).
    IF lv_off >= 0.
      ASSIGN COMPONENT lv_prefix(lv_off) OF STRUCTURE val TO <sub>.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      result = scan_flag_prefix( val    = <sub>
                                 prefix = substring( val = lv_prefix
                                                     off = lv_off + 1 ) ).
      RETURN.
    ENDIF.

    lv_len = strlen( lv_prefix ).
    lt_attri = rtti_get_t_attri_by_any( val ).
    LOOP AT lt_attri REFERENCE INTO ls_attri.
      IF strlen( ls_attri->name ) <= lv_len.
        CONTINUE.
      ENDIF.
      IF NOT ( lv_len = 0 OR ls_attri->name(lv_len) = lv_prefix ).
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO <flag>.
      IF sy-subrc <> 0 OR <flag> IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT ls_attri->name+lv_len INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_rap_element.

    DATA lt_suffix TYPE string_table.
    lt_suffix = scan_flag_prefix( val       = val
                                        prefix = `%ELEMENT-` ).
    result = concat_lines_of( table = lt_suffix
                              sep   = `, ` ).

  ENDMETHOD.

  METHOD msg_get_rap_state_area.

    result = get_comp_str( val     = val
                           comp = `%STATE_AREA` ).

  ENDMETHOD.

  METHOD msg_get_rap_action.

    DATA lt_suffix TYPE string_table.
    DATA temp29 TYPE string.
    DATA temp30 TYPE string.
    lt_suffix = scan_flag_prefix( val       = val
                                        prefix = `%OP-%ACTION-` ).
    CLEAR temp29.
    READ TABLE lt_suffix INTO temp30 INDEX 1.
    IF sy-subrc = 0.
      temp29 = temp30.
    ENDIF.
    result = temp29.

  ENDMETHOD.

  METHOD msg_get_rap_pid.

    result = get_comp_str( val     = val
                           comp = `%PID` ).

  ENDMETHOD.

  METHOD msg_get_rap_cid.

    result = get_comp_str( val     = val
                           comp = `%CID` ).

  ENDMETHOD.

  METHOD msg_get_rap_tky.

    FIELD-SYMBOLS <tky> TYPE any.
    ASSIGN COMPONENT `%TKY` OF STRUCTURE val TO <tky>.
    IF sy-subrc <> 0 OR <tky> IS INITIAL.
      RETURN.
    ENDIF.
    result = msg_get_rap_flatten( <tky> ).

  ENDMETHOD.

  METHOD msg_get_rap_flatten.

    DATA lv_kind TYPE string.
    DATA lt_attri TYPE abap_component_tab.
    DATA lt_part TYPE string_table.
    DATA temp31 LIKE LINE OF lt_attri.
    DATA ls_attri LIKE REF TO temp31.
      FIELD-SYMBOLS <comp> TYPE any.
      DATA lv_sub_kind TYPE string.
        DATA lv_sub TYPE string.
            DATA lv_str TYPE string.
            DATA temp32 LIKE LINE OF lt_part.
    lv_kind = rtti_get_type_kind( val ).
    IF lv_kind <> cl_abap_datadescr=>typekind_struct1
        AND lv_kind <> cl_abap_datadescr=>typekind_struct2.
      RETURN.
    ENDIF.

    lt_attri = rtti_get_t_attri_by_any( val ).

    LOOP AT lt_attri REFERENCE INTO ls_attri.
      ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO <comp>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      lv_sub_kind = rtti_get_type_kind( <comp> ).
      IF lv_sub_kind = cl_abap_datadescr=>typekind_struct1
          OR lv_sub_kind = cl_abap_datadescr=>typekind_struct2.
        lv_sub = msg_get_rap_flatten( <comp> ).
        IF lv_sub IS NOT INITIAL.
          INSERT lv_sub INTO TABLE lt_part.
        ENDIF.
      ELSEIF <comp> IS NOT INITIAL AND rtti_check_printable( <comp> ) = abap_true.
        " the printable test does what the TRY around this could not: a
        " TABLE component into the string below is a MOVE type conflict and
        " therefore a runtime error, which no CATCH takes (see msg_map). The
        " TRY stays for the conversions that ARE class-based - a character
        " value the packed/numeric target refuses
        TRY.
            lv_str = <comp>.
            temp32 = |{ ls_attri->name }={ lv_str }|.
            INSERT temp32 INTO TABLE lt_part.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.
    ENDLOOP.

    result = concat_lines_of( table = lt_part
                              sep   = `, ` ).

  ENDMETHOD.

  METHOD msg_get_rap_meta.

    DATA lv TYPE string.
      DATA temp33 TYPE /z2ui5/cl_lock_context=>ty_s_name_value.
      DATA temp34 TYPE /z2ui5/cl_lock_context=>ty_s_name_value.
      DATA temp35 TYPE /z2ui5/cl_lock_context=>ty_s_name_value.
      DATA temp36 TYPE /z2ui5/cl_lock_context=>ty_s_name_value.
      DATA temp37 TYPE /z2ui5/cl_lock_context=>ty_s_name_value.
      DATA temp38 TYPE /z2ui5/cl_lock_context=>ty_s_name_value.

    lv = msg_get_rap_element( val ).
    IF lv IS NOT INITIAL.
      CLEAR temp33.
      temp33-n = `element`.
      temp33-v = lv.
      INSERT temp33 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_state_area( val ).
    IF lv IS NOT INITIAL.
      CLEAR temp34.
      temp34-n = `state_area`.
      temp34-v = lv.
      INSERT temp34 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_action( val ).
    IF lv IS NOT INITIAL.
      CLEAR temp35.
      temp35-n = `action`.
      temp35-v = lv.
      INSERT temp35 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_pid( val ).
    IF lv IS NOT INITIAL.
      CLEAR temp36.
      temp36-n = `pid`.
      temp36-v = lv.
      INSERT temp36 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_cid( val ).
    IF lv IS NOT INITIAL.
      CLEAR temp37.
      temp37-n = `cid`.
      temp37-v = lv.
      INSERT temp37 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_tky( val ).
    IF lv IS NOT INITIAL.
      CLEAR temp38.
      temp38-n = `tky`.
      temp38-v = lv.
      INSERT temp38 INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD msg_get_rap_fail_text.
    " the base values of IF_ABAP_BEHV=>T_FAIL_CAUSE, read on an S/4HANA
    " system (2026-11-13) - HTTP-like codes, not a running number
    DATA temp39 TYPE string.
    CASE cause.
      WHEN 0.
        temp39 = `Operation failed`.
      WHEN 401.
        temp39 = `Authorization failure`.
      WHEN 404.
        temp39 = `Entity not found`.
      WHEN 409.
        temp39 = `Concurrent modification`.
      WHEN 423.
        temp39 = `Entity is locked`.
      WHEN 424.
        temp39 = `Dependent operation failed`.
      WHEN 501.
        temp39 = `Operation not implemented`.
      WHEN 4221.
        temp39 = `Operation disabled`.
      WHEN 4222.
        temp39 = `Entity is read-only`.
      WHEN OTHERS.
        temp39 = |Operation failed (cause code { cause })|.
    ENDCASE.
    result = temp39.
  ENDMETHOD.

  METHOD dyn_call.

    DATA lo_descr  TYPE REF TO cl_abap_typedescr.
    DATA lo_class  TYPE REF TO cl_abap_objectdescr.
    DATA lo_owner  TYPE REF TO cl_abap_objectdescr.
    DATA lo_type   TYPE REF TO cl_abap_datadescr.
    DATA lv_member TYPE string.
    DATA lt_param  TYPE abap_parmbind_tab.
    DATA lr_arg    TYPE REF TO data.
    FIELD-SYMBOLS <ls_method> TYPE abap_methdescr.
    FIELD-SYMBOLS <ls_param>  TYPE abap_parmdescr.
    FIELD-SYMBOLS <attr>      TYPE any.
    FIELD-SYMBOLS <arg>       TYPE any.

    DATA lv_name TYPE string.
    DATA temp40 TYPE string.
    DATA lv_class_name TYPE string.
      DATA ls_intf LIKE LINE OF lo_class->interfaces.
        DATA lv_static TYPE string.
          DATA lv_attr TYPE string.
    DATA ls_in LIKE LINE OF t_param.
      DATA temp41 TYPE string.
      DATA temp42 LIKE sy-subrc.
      DATA temp43 LIKE sy-subrc.
        DATA temp44 TYPE abap_parmbind.
        DATA temp45 TYPE abap_parmbind.
    lv_name = to_upper( name ).
    temp40 = class_name.
    lv_class_name = to_upper( temp40 ).
    IF obj IS BOUND.
      " REFERENCE_IS_INITIAL - see rtti_get_t_attri_by_oref
      cl_abap_typedescr=>describe_by_object_ref( EXPORTING  p_object_ref         = obj
                                                 RECEIVING  p_descr_ref          = lo_descr
                                                 EXCEPTIONS reference_is_initial = 1
                                                            OTHERS               = 2 ).
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val = `RTTI_REFERENCE_IS_INITIAL`.
      ENDIF.
      lo_class ?= lo_descr.
    ELSE.
      lo_class ?= rtti_describe_by_name( lv_class_name ).
    ENDIF.
    lo_owner = lo_class.

    READ TABLE lo_class->methods WITH KEY name = lv_name ASSIGNING <ls_method>.
    IF <ls_method> IS ASSIGNED.
      lv_member = lv_name.
    ELSE.
      LOOP AT lo_class->interfaces INTO ls_intf.
        lo_owner ?= rtti_describe_by_name( ls_intf-name ).
        UNASSIGN <ls_method>.
        READ TABLE lo_owner->methods WITH KEY name = lv_name ASSIGNING <ls_method>.
        IF <ls_method> IS ASSIGNED.
          lv_member = |{ ls_intf-name }~{ lv_name }|.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF lv_member IS INITIAL.
      " no method - an attribute (XCO: `transport->objects->all`)
      IF obj IS BOUND.
        ASSIGN obj->(lv_name) TO <attr>.
      ELSE.
        lv_static = |{ lv_class_name }=>{ lv_name }|.
        ASSIGN (lv_static) TO <attr>.
      ENDIF.
      IF <attr> IS NOT ASSIGNED AND obj IS BOUND.
        LOOP AT lo_class->interfaces INTO ls_intf.
          lv_attr = |{ ls_intf-name }~{ lv_name }|.
          UNASSIGN <attr>.
          ASSIGN obj->(lv_attr) TO <attr>.
          IF <attr> IS ASSIGNED.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDIF.
      IF <attr> IS NOT ASSIGNED.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val = |{ lo_class->get_relative_name( ) } has no member { lv_name }|.
      ENDIF.
      GET REFERENCE OF <attr> INTO result.
      RETURN.
    ENDIF.

    " the values the caller passes in: typed like the parameter - a dynamic
    " call does not convert, a string for a CHAR parameter is a dump
    LOOP AT t_param INTO ls_in.
      UNASSIGN <ls_param>.
      temp41 = to_upper( ls_in-name ).
      READ TABLE <ls_method>-parameters WITH KEY name = temp41 ASSIGNING <ls_param>.
      IF <ls_param> IS ASSIGNED AND ls_in-kind = cl_abap_objectdescr=>exporting AND ls_in-value IS BOUND.
        " PARAMETER_NOT_FOUND and METHOD_NOT_FOUND are classic exceptions:
        " called functionally, they end the program where no CATCH sees them
        lo_owner->get_method_parameter_type( EXPORTING  p_method_name       = <ls_method>-name
                                                        p_parameter_name    = <ls_param>-name
                                             RECEIVING  p_descr_ref         = lo_type
                                             EXCEPTIONS parameter_not_found = 1
                                                        method_not_found    = 2
                                                        OTHERS              = 3 ).
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
            EXPORTING
              val = |DYN_CALL: no type for parameter { <ls_param>-name } of { <ls_method>-name }|.
        ENDIF.
        ASSIGN ls_in-value->* TO <arg>.
        ls_in-value = dyn_value( type = lo_type
                                 val  = <arg> ).
        UNASSIGN <arg>.
      ENDIF.
      ls_in-name = to_upper( ls_in-name ).
      INSERT ls_in INTO TABLE lt_param.
    ENDLOOP.
    LOOP AT <ls_method>-parameters ASSIGNING <ls_param>.

      temp43 = sy-subrc.
      READ TABLE lt_param WITH KEY name = <ls_param>-name TRANSPORTING NO FIELDS.
      temp42 = sy-subrc.
      sy-subrc = temp43.
      IF temp42 = 0.
        CONTINUE.
      ENDIF.

      " every parameter of the method has a type - see the loop above
      lo_owner->get_method_parameter_type( EXPORTING  p_method_name       = <ls_method>-name
                                                      p_parameter_name    = <ls_param>-name
                                           RECEIVING  p_descr_ref         = lo_type
                                           EXCEPTIONS parameter_not_found = 1
                                                      method_not_found    = 2
                                                      OTHERS              = 3 ).
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val = |DYN_CALL: no type for parameter { <ls_param>-name } of { <ls_method>-name }|.
      ENDIF.

      IF <ls_param>-parm_kind = cl_abap_objectdescr=>returning.
        CREATE DATA result TYPE HANDLE lo_type.
        CLEAR temp44.
        temp44-name = <ls_param>-name.
        temp44-kind = cl_abap_objectdescr=>receiving.
        temp44-value = result.
        INSERT temp44 INTO TABLE lt_param.

      ELSEIF <ls_param>-parm_kind = cl_abap_objectdescr=>importing
          AND arg IS SUPPLIED
          AND lr_arg IS NOT BOUND
          AND ( ( arg_name IS INITIAL AND <ls_param>-is_optional = abap_false )
             OR <ls_param>-name = to_upper( arg_name ) ).
        lr_arg = dyn_value( type = lo_type
                            val  = arg ).
        CLEAR temp45.
        temp45-name = <ls_param>-name.
        temp45-kind = cl_abap_objectdescr=>exporting.
        temp45-value = lr_arg.
        INSERT temp45 INTO TABLE lt_param.
      ENDIF.

    ENDLOOP.

    IF obj IS BOUND.
      CALL METHOD obj->(lv_member)
        PARAMETER-TABLE lt_param.
    ELSE.
      CALL METHOD (lv_class_name)=>(lv_member)
        PARAMETER-TABLE lt_param.
    ENDIF.

  ENDMETHOD.

  METHOD dyn_value.

    DATA lr_line TYPE REF TO data.
    FIELD-SYMBOLS <value> TYPE any.
    FIELD-SYMBOLS <lt_out> TYPE ANY TABLE.
    FIELD-SYMBOLS <lt_in>  TYPE ANY TABLE.
    FIELD-SYMBOLS <line>   TYPE any.
    FIELD-SYMBOLS <ls_in>  TYPE any.
        DATA temp46 TYPE REF TO cl_abap_tabledescr.
        DATA lo_line_type TYPE REF TO cl_abap_datadescr.

    TRY.
        CREATE DATA result TYPE HANDLE type.
      CATCH cx_sy_create_data_error.
        " a generic parameter (CLIKE, ANY, DATA): the value as it is
        GET REFERENCE OF val INTO result.
        RETURN.
    ENDTRY.
    ASSIGN result->* TO <value>.

    CASE type->kind.
      WHEN cl_abap_typedescr=>kind_ref.
        <value> ?= val.
      WHEN cl_abap_typedescr=>kind_table.
        " a table of filters and the like: one cast per line
        temp46 ?= type.
        lo_line_type = temp46->get_table_line_type( ).
        ASSIGN <value> TO <lt_out>.
        ASSIGN val TO <lt_in>.
        LOOP AT <lt_in> ASSIGNING <ls_in>.
          CREATE DATA lr_line TYPE HANDLE lo_line_type.
          ASSIGN lr_line->* TO <line>.
          CASE lo_line_type->kind.
            WHEN cl_abap_typedescr=>kind_ref.
              <line> ?= <ls_in>.
            WHEN cl_abap_typedescr=>kind_struct.
              MOVE-CORRESPONDING <ls_in> TO <line>.
            WHEN OTHERS.
              <line> = <ls_in>.
          ENDCASE.
          INSERT <line> INTO TABLE <lt_out>.
        ENDLOOP.
      WHEN cl_abap_typedescr=>kind_struct.
        IF cl_abap_typedescr=>describe_by_data( val )->kind = cl_abap_typedescr=>kind_struct.
          MOVE-CORRESPONDING val TO <value>.
        ELSE.
          <value> = val.
        ENDIF.
      WHEN OTHERS.
        <value> = val.
    ENDCASE.

  ENDMETHOD.

  METHOD dyn_call_obj.

    FIELD-SYMBOLS <obj> TYPE any.
      DATA lr_value TYPE REF TO data.

    IF arg IS SUPPLIED.
      lr_value = dyn_call( obj        = obj
                                 class_name = class_name
                                 name       = name
                                 arg        = arg
                                 arg_name   = arg_name
                                 t_param    = t_param ).
    ELSE.
      lr_value = dyn_call( obj        = obj
                           class_name = class_name
                           name       = name
                           t_param    = t_param ).
    ENDIF.
    IF lr_value IS NOT BOUND.
      RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
        EXPORTING
          val = |{ name } returns nothing|.
    ENDIF.
    ASSIGN lr_value->* TO <obj>.
    result ?= <obj>.

  ENDMETHOD.

  METHOD lock_get_dequeue_by_enqueue.

    result = replace( val  = c_trim_upper( val )
                      sub  = `ENQUEUE_`
                      with = `DEQUEUE_` ).

  ENDMETHOD.

  METHOD lock_read.

    DATA lr_enq TYPE REF TO data.
    FIELD-SYMBOLS <lt_enq>   TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_enq>   TYPE any.
    FIELD-SYMBOLS <lv_value> TYPE any.
    DATA lv_client     TYPE c LENGTH 3.
    DATA lv_name       TYPE c LENGTH 30.
    DATA lv_uname      TYPE c LENGTH 12.
    DATA lt_param      TYPE abap_func_parmbind_tab.
    DATA ls_param      TYPE abap_func_parmbind.
    DATA lt_exception  TYPE abap_func_excpbind_tab.
    DATA ls_exception  TYPE abap_func_excpbind.
    DATA lv_function   TYPE string.
    DATA ls_lock       TYPE ty_s_lock.
        DATA lx_error TYPE REF TO /z2ui5/cx_lock_error.
        DATA lx_root TYPE REF TO cx_root.

    x_raise_on_cloud( `lock_read` ).

    TRY.
        CREATE DATA lr_enq TYPE STANDARD TABLE OF (`SEQG3`).
        ASSIGN lr_enq->* TO <lt_enq>.

        IF client IS INITIAL.
          lv_client = context_get_sy( )-mandt.
        ELSE.
          lv_client = client.
        ENDIF.
        " table and user names are upper case in the lock table - a name
        " given in lower case found no entry
        lv_name  = to_upper( lock_object ).
        lv_uname = to_upper( user ).

        ls_param-name = `GCLIENT`.
        ls_param-kind = abap_func_exporting.
        GET REFERENCE OF lv_client INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_param-name = `GNAME`.
        GET REFERENCE OF lv_name INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_param-name = `GUNAME`.
        GET REFERENCE OF lv_uname INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_param-name = `ENQ`.
        ls_param-kind = abap_func_tables.
        GET REFERENCE OF <lt_enq> INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_exception-name  = `ERROR_MESSAGE`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.
        ls_exception-name  = `OTHERS`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.

        lv_function = `ENQUEUE_READ`.
        CALL FUNCTION lv_function
          PARAMETER-TABLE lt_param
          EXCEPTION-TABLE lt_exception.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE /z2ui5/cx_lock_error EXPORTING val = `LOCK_READ_FAILED`.
        ENDIF.

        LOOP AT <lt_enq> ASSIGNING <ls_enq>.
          CLEAR ls_lock.
          ASSIGN COMPONENT `GNAME` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-lock_object = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GARG` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-argument = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GUNAME` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-user = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GMODE` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-mode = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GCLIENT` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-client = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GTDATE` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-date = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GTTIME` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-time = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GUSR` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-owner = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GUSRVB` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-owner_vb = <lv_value>.
          ENDIF.
          INSERT ls_lock INTO TABLE result.
        ENDLOOP.

      CATCH /z2ui5/cx_lock_error INTO lx_error.
        RAISE EXCEPTION lx_error.
      CATCH cx_root INTO lx_root.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error EXPORTING val = lx_root.
    ENDTRY.

  ENDMETHOD.

  METHOD lock_delete_entries.

    DATA lr_enq TYPE REF TO data.
    FIELD-SYMBOLS <lt_enq>   TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_enq>   TYPE any.
    FIELD-SYMBOLS <lv_value> TYPE any.
    DATA lr_row        TYPE REF TO data.
    DATA ls_lock       TYPE ty_s_lock.
    DATA lv_check_upd  TYPE i.
    DATA lv_subrc      TYPE sy-subrc.
    DATA lt_param      TYPE abap_func_parmbind_tab.
    DATA ls_param      TYPE abap_func_parmbind.
    DATA lt_exception  TYPE abap_func_excpbind_tab.
    DATA ls_exception  TYPE abap_func_excpbind.
    DATA lv_function   TYPE string.
        DATA temp3 TYPE xsdboolean.

    " the lock table is not there on ABAP Cloud: abap_false read as
    " "ENQUE_DELETE refused them"
    x_raise_on_cloud( `lock_delete_entries` ).

    TRY.
        CREATE DATA lr_enq TYPE STANDARD TABLE OF (`SEQG3`).
        ASSIGN lr_enq->* TO <lt_enq>.
        CREATE DATA lr_row TYPE (`SEQG3`).
        ASSIGN lr_row->* TO <ls_enq>.

        LOOP AT t_lock INTO ls_lock.
          CLEAR <ls_enq>.
          ASSIGN COMPONENT `GNAME` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            <lv_value> = ls_lock-lock_object.
          ENDIF.
          ASSIGN COMPONENT `GARG` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            <lv_value> = ls_lock-argument.
          ENDIF.
          ASSIGN COMPONENT `GUNAME` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            <lv_value> = ls_lock-user.
          ENDIF.
          ASSIGN COMPONENT `GMODE` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            <lv_value> = ls_lock-mode.
          ENDIF.
          ASSIGN COMPONENT `GCLIENT` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            <lv_value> = ls_lock-client.
          ENDIF.
          ASSIGN COMPONENT `GUSR` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            <lv_value> = ls_lock-owner.
          ENDIF.
          ASSIGN COMPONENT `GUSRVB` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            <lv_value> = ls_lock-owner_vb.
          ENDIF.
          INSERT <ls_enq> INTO TABLE <lt_enq>.
        ENDLOOP.

        IF <lt_enq> IS INITIAL.
          result = abap_true.
          RETURN.
        ENDIF.

        ls_param-name = `CHECK_UPD_REQUESTS`.
        ls_param-kind = abap_func_exporting.
        GET REFERENCE OF lv_check_upd INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_param-name = `SUBRC`.
        ls_param-kind = abap_func_importing.
        GET REFERENCE OF lv_subrc INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_param-name = `ENQ`.
        ls_param-kind = abap_func_tables.
        GET REFERENCE OF <lt_enq> INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_exception-name  = `ERROR_MESSAGE`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.
        ls_exception-name  = `OTHERS`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.

        lv_function = `ENQUE_DELETE`.
        CALL FUNCTION lv_function
          PARAMETER-TABLE lt_param
          EXCEPTION-TABLE lt_exception.

        temp3 = boolc( sy-subrc = 0 AND lv_subrc = 0 ).
        result = temp3.

      CATCH cx_root.
        result = abap_false.
    ENDTRY.

  ENDMETHOD.

  METHOD auth_check.

    DATA lv_object   TYPE c LENGTH 10.
    DATA lv_field    TYPE c LENGTH 10.
    DATA lv_value    TYPE c LENGTH 40.
    DATA lv_activity TYPE c LENGTH 2.
    DATA temp4 TYPE xsdboolean.

    lv_object   = object.
    lv_field    = field.
    lv_value    = value.
    lv_activity = activity.

    " an object without the field ACTVT (S_ADMI_FCD, S_TCODE) is checked
    " with an empty activity - naming a field the object does not have is
    " a failed check, never a granted one
    IF lv_activity IS INITIAL.
      AUTHORITY-CHECK OBJECT lv_object
        ID lv_field FIELD lv_value.
    ELSE.
      AUTHORITY-CHECK OBJECT lv_object
        ID lv_field FIELD lv_value
        ID 'ACTVT' FIELD lv_activity.
    ENDIF.

    temp4 = boolc( sy-subrc = 0 ).
    result = temp4.

  ENDMETHOD.

  METHOD text_get.

    DATA lv_msgid TYPE c LENGTH 20.
    DATA lv_msgno TYPE n LENGTH 3.
    DATA lv_msgv1 TYPE c LENGTH 50.
    DATA lv_msgv2 TYPE c LENGTH 50.
    DATA lv_msgv3 TYPE c LENGTH 50.
    DATA lv_msgv4 TYPE c LENGTH 50.
    DATA lv_langu TYPE c LENGTH 1.
    DATA lv_text  TYPE c LENGTH 73.
          DATA lv_tab TYPE string.
            DATA temp47 TYPE string_table.
            DATA temp1 TYPE string.
            DATA temp2 TYPE string.
            DATA temp3 TYPE string.
            DATA temp4 TYPE string.
            DATA lt_var LIKE temp47.
              DATA lv_var LIKE LINE OF lt_var.

    lv_msgid = msgid.
    lv_msgno = msgno.
    lv_msgv1 = v1.
    lv_msgv2 = v2.
    lv_msgv3 = v3.
    lv_msgv4 = v4.
    " a two-letter ISO code is the SAP key first: moved as it is, `ES` was
    " cut to `E` and read the English text
    lv_langu = sys_langu( langu ).

    " another language than the logon one: the text from T100, the
    " variables put in as MESSAGE does (&1..&4, or & in their order)
    IF lv_langu IS NOT INITIAL AND lv_langu <> sy-langu AND check_abap_cloud( ) = abap_false.
      TRY.
          lv_tab = `T100`.
          SELECT SINGLE text FROM (lv_tab) INTO lv_text
            WHERE sprsl = lv_langu AND arbgb = lv_msgid AND msgnr = lv_msgno.
          IF sy-subrc = 0.
            result = lv_text.
            CLEAR temp47.
            temp1 = condense( lv_msgv1 ).
            INSERT temp1 INTO TABLE temp47.
            temp2 = condense( lv_msgv2 ).
            INSERT temp2 INTO TABLE temp47.
            temp3 = condense( lv_msgv3 ).
            INSERT temp3 INTO TABLE temp47.
            temp4 = condense( lv_msgv4 ).
            INSERT temp4 INTO TABLE temp47.
            lt_var = temp47.
            IF result CS `&1` OR result CS `&2` OR result CS `&3` OR result CS `&4`.
              LOOP AT lt_var INTO lv_var.
                result = replace( val  = result
                                  sub  = |&{ sy-tabix }|
                                  with = lv_var
                                  occ  = 0 ).
              ENDLOOP.
            ELSE.
              LOOP AT lt_var INTO lv_var.
                result = replace( val  = result
                                  sub  = `&`
                                  with = lv_var ).
              ENDLOOP.
            ENDIF.
            RETURN.
          ENDIF.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDIF.

    " MESSAGE ... INTO builds the text on every release and on ABAP Cloud,
    " where MESSAGE_TEXT_BUILD is not released
    TRY.
        MESSAGE ID lv_msgid TYPE `I` NUMBER lv_msgno
                WITH lv_msgv1 lv_msgv2 lv_msgv3 lv_msgv4
                INTO result.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    IF result IS INITIAL.
      result = |{ lv_msgid } { lv_msgno }: { lv_msgv1 } { lv_msgv2 } { lv_msgv3 } { lv_msgv4 }|.
    ENDIF.

  ENDMETHOD.

  METHOD lock_call_function.

    DATA lt_param      TYPE abap_func_parmbind_tab.
    DATA ls_param      TYPE abap_func_parmbind.
    DATA ls_lock_param TYPE ty_s_lock_param.
    DATA lr_value      TYPE REF TO data.
    DATA lt_exception  TYPE abap_func_excpbind_tab.
    DATA ls_exception  TYPE abap_func_excpbind.
    DATA lv_function   TYPE string.
    DATA lt_interface  TYPE ty_t_fm_param.
    FIELD-SYMBOLS <value> TYPE any.
    DATA lv_namespace TYPE string.
    DATA lv_base LIKE lv_function.
      DATA lv_ns_end TYPE i.
TYPES BEGIN OF ty_s_cloud_param.
TYPES name TYPE string.
TYPES value TYPE REF TO data.
TYPES END OF ty_s_cloud_param.
TYPES BEGIN OF ty_s_table_mode.
TYPES table_name TYPE string.
TYPES mode TYPE string.
TYPES END OF ty_s_table_mode.
      TYPES temp1 TYPE STANDARD TABLE OF ty_s_cloud_param WITH DEFAULT KEY.
DATA lt_cloud_param TYPE temp1.
      TYPES temp3 TYPE STANDARD TABLE OF ty_s_table_mode WITH DEFAULT KEY.
DATA lt_table_mode TYPE temp3.
      DATA lt_extra TYPE abap_parmbind_tab.
      FIELD-SYMBOLS <owner> TYPE any.
          DATA lv_lock_object TYPE string.
            DATA lv_pname TYPE string.
              DATA temp49 TYPE abap_parmbind.
              DATA temp50 TYPE ty_s_table_mode.
              DATA temp51 TYPE ty_s_cloud_param.
            DATA temp52 LIKE REF TO lt_table_mode.
DATA temp2 TYPE abap_parmbind.
            DATA temp53 TYPE abap_parmname.
          DATA lo_lock TYPE REF TO object.
          DATA temp54 TYPE string.
          DATA lx_cloud TYPE REF TO cx_root.
          DATA temp55 TYPE i.
      DATA temp5 TYPE xsdboolean.
          DATA ls_interface LIKE LINE OF lt_interface.
        DATA temp6 TYPE xsdboolean.
        DATA lx_call TYPE REF TO cx_root.

    CLEAR subrc.
    CLEAR result.
    CLEAR message.
    CLEAR owner.
    lv_function = c_trim_upper( val ).
    " the name without a namespace in front (/ABC/ENQUEUE_EZOBJ): ENQUEUE_
    " or DEQUEUE_ is read from there, the lock object keeps the namespace
    lv_namespace = ``.
    lv_base = lv_function.
    IF strlen( lv_function ) > 1 AND lv_function(1) = `/`.
      lv_ns_end = find( val = lv_function
                              sub = `/`
                              off = 1 ).
      IF lv_ns_end > 1.
        lv_namespace = substring( val = lv_function
                                  len = lv_ns_end + 1 ).
        lv_base = substring( val = lv_function
                             off = lv_ns_end + 1 ).
      ENDIF.
    ENDIF.

    IF check_abap_cloud( ) = abap_true.
      " the function modules are not released - the lock object API is.
      " What the generated module takes as parameters of its own is a
      " parameter of its own there too: MODE_<table> the lock mode of a
      " table (IT_TABLE_MODE), _SCOPE and _WAIT; the key fields are the
      " lock argument (IT_PARAMETER). X_<field> and _COLLECT have no
      " counterpart and are left out
      CLEAR gv_lock_owner.
      TRY.
          lv_lock_object = lv_namespace && substring( val = lv_base
                                                            off = 8 ).
          LOOP AT t_param INTO ls_lock_param.
            lv_pname = c_trim_upper( ls_lock_param-name ).
            CREATE DATA lr_value TYPE string.
            ASSIGN lr_value->* TO <value>.
            <value> = ls_lock_param-value.
            IF lv_pname = `_SCOPE` OR lv_pname = `_WAIT`.
              CLEAR temp49.
              temp49-name = lv_pname.
              temp49-kind = cl_abap_objectdescr=>exporting.
              temp49-value = lr_value.
              INSERT temp49 INTO TABLE lt_extra.
            ELSEIF lv_pname CP `MODE_*`.
              CLEAR temp50.
              temp50-table_name = substring( val = lv_pname off = 5 ).
              temp50-mode = ls_lock_param-value.
              INSERT temp50 INTO TABLE lt_table_mode.
            ELSEIF lv_pname CP `X_*` OR lv_pname = `_COLLECT`.
              CONTINUE.
            ELSE.
              CLEAR temp51.
              temp51-name = lv_pname.
              temp51-value = lr_value.
              INSERT temp51 INTO TABLE lt_cloud_param.
            ENDIF.
          ENDLOOP.
          IF lt_table_mode IS NOT INITIAL AND lv_base CP `ENQUEUE_*`.
            GET REFERENCE OF lt_table_mode INTO temp52.
CLEAR temp2.
temp2-name = `IT_TABLE_MODE`.
temp2-kind = cl_abap_objectdescr=>exporting.
temp2-value = temp52.
INSERT temp2 INTO TABLE lt_extra.
          ENDIF.
          IF lv_base CP `DEQUEUE_*`.
            " _WAIT is a parameter of the enqueue only
            temp53 = `_WAIT`.
            DELETE lt_extra WHERE name = temp53.
          ENDIF.
          lo_lock = dyn_call_obj( class_name = `CL_ABAP_LOCK_OBJECT_FACTORY`
                                        name       = `GET_INSTANCE`
                                        arg        = lv_lock_object ).
          IF lv_base CP `DEQUEUE_*`.
            temp54 = `DEQUEUE`.
          ELSE.
            temp54 = `ENQUEUE`.
          ENDIF.
          dyn_call( obj      = lo_lock
                    name     = temp54
                    arg      = lt_cloud_param
                    arg_name = `IT_PARAMETER`
                    t_param  = lt_extra ).
          subrc = 0.
        CATCH cx_root INTO lx_cloud.
          IF cl_abap_classdescr=>get_class_name( lx_cloud ) CS `FOREIGN_LOCK`.
            temp55 = 1.
          ELSEIF cl_abap_classdescr=>get_class_name( lx_cloud ) CS `LOCK`.
            temp55 = 4.
          ELSE.
            temp55 = 99.
          ENDIF.
          subrc = temp55.
          " the user holding the lock is an attribute of the exception -
          " lock_get_owner reads it from here, the lock table is not
          " released
          IF subrc = 1.
            ASSIGN lx_cloud->(`USER_NAME`) TO <owner>.
            IF <owner> IS ASSIGNED.
              gv_lock_owner = <owner>.
            ENDIF.
          ENDIF.
      ENDTRY.
      temp5 = boolc( subrc = 0 ).
      result = temp5.
      IF subrc = 1.
        owner = gv_lock_owner.
        message = |{ lv_function }: locked by { gv_lock_owner }|.
      ELSEIF subrc <> 0 AND lx_cloud IS BOUND.
        message = |{ lv_function }: { lx_cloud->get_text( ) }|.
      ENDIF.
      RETURN.
    ENDIF.

    TRY.
        " the types of the module's parameters - where they cannot be read
        " the values go as strings, as before
        TRY.
            lt_interface = sys_fm_get_interface( lv_function ).
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.

        LOOP AT t_param INTO ls_lock_param.
          ls_param-name = c_trim_upper( ls_lock_param-name ).
          ls_param-kind = abap_func_exporting.
          CLEAR lr_value.
          LOOP AT lt_interface INTO ls_interface
               WHERE parameter = ls_param-name AND paramclass = `I`.
            TRY.
                lr_value = sys_fm_create_param( ls_interface ).
              CATCH cx_root ##NO_HANDLER.
            ENDTRY.
            EXIT.
          ENDLOOP.
          IF lr_value IS NOT BOUND.
            CREATE DATA lr_value TYPE string.
          ENDIF.
          ASSIGN lr_value->* TO <value>.
          <value> = ls_lock_param-value.
          ls_param-value = lr_value.
          INSERT ls_param INTO TABLE lt_param.
        ENDLOOP.

        " every generated ENQUEUE_ module has FOREIGN_LOCK - the one
        " failure that means "someone else holds it"
        IF lv_base CP `ENQUEUE_*`.
          ls_exception-name  = `FOREIGN_LOCK`.
          ls_exception-value = 1.
          INSERT ls_exception INTO TABLE lt_exception.
        ENDIF.
        " a MESSAGE TYPE E of the module would end the request
        ls_exception-name  = `ERROR_MESSAGE`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.
        ls_exception-name  = `OTHERS`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.

        CALL FUNCTION lv_function
          PARAMETER-TABLE lt_param
          EXCEPTION-TABLE lt_exception.

        subrc = sy-subrc.
        temp6 = boolc( subrc = 0 ).
        result = temp6.
        " the kernel names the user holding the lock in the first message
        " variable; any other failure has the message of the module
        IF subrc = 1.
          owner = sy-msgv1.
          message = |{ lv_function }: locked by { sy-msgv1 }|.
        ELSEIF subrc <> 0 AND sy-msgid IS NOT INITIAL.
          message = |{ lv_function }: { text_get( msgid = sy-msgid
                                                  msgno = sy-msgno
                                                  v1    = sy-msgv1
                                                  v2    = sy-msgv2
                                                  v3    = sy-msgv3
                                                  v4    = sy-msgv4 ) }|.
        ELSEIF subrc <> 0.
          message = |{ lv_function } failed (sy-subrc { subrc })|.
        ENDIF.

      CATCH cx_root INTO lx_call.
        subrc = 99.
        result = abap_false.
        message = |{ lv_function }: { lx_call->get_text( ) }|.
    ENDTRY.

  ENDMETHOD.

  METHOD check_msg_container.

    DATA lv_kind TYPE string.
    DATA temp7 TYPE xsdboolean.
    lv_kind = rtti_get_type_kind( val ).
    temp7 = boolc( lv_kind = cl_abap_datadescr=>typekind_table
OR lv_kind = cl_abap_datadescr=>typekind_struct1
OR lv_kind = cl_abap_datadescr=>typekind_struct2
OR lv_kind = cl_abap_datadescr=>typekind_oref ).
    result = temp7.

  ENDMETHOD.

  METHOD msg_get_by_oref_attri.

    FIELD-SYMBOLS <comp> TYPE any.
    DATA lt_attri_o TYPE abap_attrdescr_tab.
    DATA temp56 LIKE LINE OF lt_attri_o.
    DATA ls_attri_o LIKE REF TO temp56.

    result = is_msg.
    lt_attri_o = rtti_get_t_attri_by_oref( io_obj ).
    LOOP AT lt_attri_o REFERENCE INTO ls_attri_o "#EC CI_SORTSEQ
         WHERE visibility = cv_objectdescr_public.
      " UNASSIGN + IS ASSIGNED, not sy-subrc - the loop-carried case (see
      " error_get_attributes). Here a stale 0 maps the PREVIOUS attribute's
      " value onto this one's name, i.e. a message id, number or placeholder
      " taken from the wrong attribute
      UNASSIGN <comp>.
      ASSIGN io_obj->(ls_attri_o->name) TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      result = msg_map( name = ls_attri_o->name
                        val  = <comp>
                        msg  = result ).
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_internal_tab.

    " the RAP shape is a property of the ROW TYPE: decided on the first
    " structured row and handed down, not asked of every row - the check
    " describes every table component of a row, which a business table of a
    " few thousand rows paid a few thousand times before the box even
    " decided it carries no message at all
    DATA lv_rap LIKE abap_false.
    DATA lv_first LIKE abap_true.
    FIELD-SYMBOLS <row> TYPE ANY.
        DATA lv_row_kind TYPE string.
    lv_rap = abap_false.
    lv_first = abap_true.
    LOOP AT it_tab ASSIGNING <row>.
      IF lv_first = abap_true.
        lv_first = abap_false.
        lv_row_kind = rtti_get_type_kind( <row> ).
        IF lv_row_kind = cl_abap_datadescr=>typekind_struct1
            OR lv_row_kind = cl_abap_datadescr=>typekind_struct2.
          lv_rap = check_is_rap_struct( <row> ).
        ENDIF.
      ENDIF.
      IF lv_rap = abap_true AND <row> IS NOT INITIAL.
        INSERT LINES OF msg_get_rap( <row> ) INTO TABLE result.
      ELSE.
        INSERT LINES OF msg_get_internal( val          = <row>
                                          iv_check_rap = abap_false ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD x_raise_on_cloud.

    IF check_abap_cloud( ) IS NOT INITIAL.
      RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
        EXPORTING
          val = |{ method }: not available on ABAP Cloud|.
    ENDIF.

  ENDMETHOD.

  METHOD sys_fm_get_interface.

    DATA lr_params      TYPE REF TO data.
    DATA lv_funcname    TYPE c LENGTH 30.
    DATA lv_destination TYPE c LENGTH 32.
    DATA lv_fm          TYPE string.
    FIELD-SYMBOLS <params> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <param>  TYPE any.
    FIELD-SYMBOLS <field>  TYPE any.
      DATA temp57 TYPE ty_s_fm_param.
      DATA ls_param LIKE temp57.
      DATA temp58 TYPE string.
      DATA temp8 TYPE xsdboolean.
      DATA temp59 TYPE string.
      DATA lv_tabname TYPE string.
      DATA temp60 TYPE string.
      DATA lv_fieldname TYPE string.

    lv_funcname    = c_trim_upper( function ).
    lv_destination = destination.
    CREATE DATA lr_params TYPE STANDARD TABLE OF (`RFC_FUNINT`).
    ASSIGN lr_params->* TO <params>.

    " a static parameter list: RFC takes no parameter table below 7.57
    " (sys_fm_call), the name stays dynamic for ABAP Cloud
    lv_fm = `RFC_GET_FUNCTION_INTERFACE`.
    IF lv_destination IS INITIAL.
      CALL FUNCTION lv_fm
        EXPORTING
          funcname      = lv_funcname
        TABLES
          params        = <params>
        EXCEPTIONS
          fu_not_found  = 1
          error_message = 3
          OTHERS        = 2.
    ELSE.
      CALL FUNCTION lv_fm
        DESTINATION lv_destination
        EXPORTING
          funcname              = lv_funcname
        TABLES
          params                = <params>
        EXCEPTIONS
          fu_not_found          = 1
          system_failure        = 2
          communication_failure = 2
          OTHERS                = 2.
    ENDIF.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
        EXPORTING
          val = |function module { lv_funcname } not found|.
    ENDIF.

    LOOP AT <params> ASSIGNING <param>.
      CLEAR temp57.
      ls_param = temp57.
      ASSIGN COMPONENT `PARAMCLASS` OF STRUCTURE <param> TO <field>.
      ls_param-paramclass = <field>.
      ASSIGN COMPONENT `PARAMETER` OF STRUCTURE <param> TO <field>.
      temp58 = <field>.
      ls_param-parameter = c_trim( temp58 ).
      ASSIGN COMPONENT `OPTIONAL` OF STRUCTURE <param> TO <field>.
      temp8 = boolc( <field> IS NOT INITIAL ).
      ls_param-optional = temp8.

      ASSIGN COMPONENT `TABNAME` OF STRUCTURE <param> TO <field>.
      temp59 = <field>.
      lv_tabname = c_trim( temp59 ).
      ASSIGN COMPONENT `FIELDNAME` OF STRUCTURE <param> TO <field>.
      temp60 = <field>.
      lv_fieldname = c_trim( temp60 ).
      IF lv_tabname IS NOT INITIAL AND lv_fieldname IS NOT INITIAL.
        ls_param-typename = |{ lv_tabname }-{ lv_fieldname }|.
      ELSEIF lv_tabname IS NOT INITIAL.
        ls_param-typename = lv_tabname.
      ELSE.
        " a built-in type: EXID is the ABAP type id - C, N, D, T, P, X keep
        " their length (sys_fm_create_param), a string for them was a type
        " conflict of the dynamic call
        ASSIGN COMPONENT `EXID` OF STRUCTURE <param> TO <field>.
        ls_param-exid = <field>.
        ASSIGN COMPONENT `INTLENGTH` OF STRUCTURE <param> TO <field>.
        IF sy-subrc = 0.
          ls_param-intlength = <field>.
        ENDIF.
        ASSIGN COMPONENT `DECIMALS` OF STRUCTURE <param> TO <field>.
        IF sy-subrc = 0.
          ls_param-decimals = <field>.
        ENDIF.
        CASE ls_param-exid.
          WHEN `y`.
            ls_param-typename = `XSTRING`.
          WHEN `I`.
            ls_param-typename = `INT4`.
          WHEN `C` OR `N` OR `D` OR `T` OR `P` OR `X` OR `F`.
            " no name - sys_fm_create_param builds the type
          WHEN OTHERS.
            ls_param-typename = `STRING`.
        ENDCASE.
      ENDIF.

      INSERT ls_param INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD sys_fm_create_param.

    DATA lo_elem TYPE REF TO cl_abap_elemdescr.
      DATA temp61 TYPE i.
      DATA lv_chars LIKE temp61.
      DATA temp62 TYPE i.
      DATA lv_bytes LIKE temp62.
          DATA lo_table TYPE REF TO cl_abap_tabledescr.

    IF param-typename IS INITIAL AND param-exid IS NOT INITIAL.
      IF param-intlength > 0.
        temp61 = param-intlength / cv_char_util_charsize.
      ELSE.
        temp61 = 1.
      ENDIF.
      lv_chars = temp61.
      IF param-intlength > 0.
        temp62 = param-intlength.
      ELSE.
        temp62 = 1.
      ENDIF.
      lv_bytes = temp62.
      CASE param-exid.
        WHEN `C`.
          lo_elem = cl_abap_elemdescr=>get_c( lv_chars ).
        WHEN `N`.
          lo_elem = cl_abap_elemdescr=>get_n( lv_chars ).
        WHEN `D`.
          lo_elem = cl_abap_elemdescr=>get_d( ).
        WHEN `T`.
          lo_elem = cl_abap_elemdescr=>get_t( ).
        WHEN `P`.
          lo_elem = cl_abap_elemdescr=>get_p( p_length   = lv_bytes
                                              p_decimals = param-decimals ).
        WHEN `X`.
          lo_elem = cl_abap_elemdescr=>get_x( lv_bytes ).
        WHEN `F`.
          lo_elem = cl_abap_elemdescr=>get_f( ).
      ENDCASE.
      IF lo_elem IS BOUND.
        IF param-paramclass = `T`.
          lo_table = cl_abap_tabledescr=>create( lo_elem ).
          CREATE DATA result TYPE HANDLE lo_table.
        ELSE.
          CREATE DATA result TYPE HANDLE lo_elem.
        ENDIF.
        RETURN.
      ENDIF.
    ENDIF.

    IF param-paramclass = `T`.
      CREATE DATA result TYPE STANDARD TABLE OF (param-typename).
    ELSE.
      CREATE DATA result TYPE (param-typename).
    ENDIF.

  ENDMETHOD.

  METHOD filter_option_negate.

    result = val.
    CASE result.
      WHEN `EQ`. result = `NE`.
      WHEN `NE`. result = `EQ`.
      WHEN `LT`. result = `GE`.
      WHEN `LE`. result = `GT`.
      WHEN `GT`. result = `LE`.
      WHEN `GE`. result = `LT`.
      WHEN `CP`. result = `NP`.
      WHEN `NP`. result = `CP`.
      WHEN `BT`. result = `NB`.
      WHEN `NB`. result = `BT`.
    ENDCASE.

  ENDMETHOD.

  METHOD filter_sql_quote.

    DATA temp63 TYPE string.
    temp63 = val.
    result = |'{ replace( val  = temp63
                          sub  = `'`
                          with = `''`
                          occ  = 0 ) }'|.

  ENDMETHOD.

  METHOD msg_get_rap_cause_value.

    " the name of an IF_ABAP_BEHV=>T_FAIL_CAUSE value to its base value;
    " -1 for a name this release does not know, which the text keeps
    " the name in a variable: a SWITCH on to_upper( ) becomes a CASE on it
    " in the 7.02 downport, which 7.02 does not take
    DATA lv_cause TYPE string.
    DATA temp64 TYPE i.
    lv_cause = to_upper( name ).
    CASE lv_cause.
      WHEN `UNSPECIFIC`.
        temp64 = 0.
      WHEN `UNAUTHORIZED`.
        temp64 = 401.
      WHEN `NOT_FOUND`.
        temp64 = 404.
      WHEN `CONFLICT`.
        temp64 = 409.
      WHEN `LOCKED`.
        temp64 = 423.
      WHEN `DEPENDENCY`.
        temp64 = 424.
      WHEN `NOT_IMPLEMENTED`.
        temp64 = 501.
      WHEN `DISABLED`.
        temp64 = 4221.
      WHEN `READONLY`.
        temp64 = 4222.
      WHEN OTHERS.
        temp64 = -1.
    ENDCASE.
    result = temp64.

  ENDMETHOD.

  METHOD lock_check_function.

    DATA lv_view TYPE c LENGTH 16.
    DATA lv_rest TYPE string.

    DATA lv_function TYPE string.
    DATA lv_namespace TYPE string.
      DATA lv_end TYPE i.
    DATA lv_name TYPE string.
        DATA lv_tab TYPE string.
        DATA temp9 TYPE xsdboolean.
    lv_function = c_trim_upper( val ).
    lv_namespace = ``.

    " a namespace in front: /ABC/ENQUEUE_EZOBJ - the lock object is /ABC/EZOBJ
    IF strlen( lv_function ) > 1 AND lv_function(1) = `/`.
      lv_end = find( val = lv_function
                           sub = `/`
                           off = 1 ).
      IF lv_end <= 1.
        RETURN.
      ENDIF.
      lv_namespace = substring( val = lv_function
                                len = lv_end + 1 ).
      lv_rest = substring( val = lv_function
                           off = lv_end + 1 ).
    ELSE.
      lv_rest = lv_function.
    ENDIF.

    IF c_starts_with( val    = lv_rest
                      prefix = `ENQUEUE_` ) = abap_true
        OR c_starts_with( val    = lv_rest
                          prefix = `DEQUEUE_` ) = abap_true.
      lv_rest = substring( val = lv_rest
                           off = 8 ).
    ELSE.
      RETURN.
    ENDIF.

    " a character set instead of a regex: PCRE is not on 7.02, POSIX not
    " on ABAP Cloud
    lv_name = |{ lv_namespace }{ lv_rest }|.
    IF lv_rest IS INITIAL
        OR lv_name CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_/`
        OR strlen( lv_name ) > 16.
      RETURN.
    ENDIF.

    IF check_abap_cloud( ) = abap_true.
      TRY.
          dyn_call_obj( class_name = `CL_ABAP_LOCK_OBJECT_FACTORY`
                        name       = `GET_INSTANCE`
                        arg        = lv_name ).
          result = abap_true.
        CATCH cx_root.
          result = abap_false.
      ENDTRY.
      RETURN.
    ENDIF.

    lv_view = lv_name.
    TRY.
        lv_tab = `DD25L`.
        SELECT SINGLE viewname
          FROM (lv_tab) INTO lv_view
          WHERE viewname = lv_view
            AND aggtype  = 'E'
            AND as4local = 'A'.
        temp9 = boolc( sy-subrc = 0 ).
        result = temp9.
      CATCH cx_root.
        result = abap_false.
    ENDTRY.

  ENDMETHOD.

  METHOD lock_get_objects.

    TYPES:
      BEGIN OF ty_s_dd25l,
        viewname TYPE c LENGTH 16,
      END OF ty_s_dd25l.
    TYPES:
      BEGIN OF ty_s_dd26s,
        viewname TYPE c LENGTH 16,
        tabname  TYPE c LENGTH 30,
        tabpos   TYPE n LENGTH 4,
      END OF ty_s_dd26s.
    TYPES temp6 TYPE STANDARD TABLE OF ty_s_dd25l WITH DEFAULT KEY.
DATA lt_view   TYPE temp6.
    TYPES temp7 TYPE STANDARD TABLE OF ty_s_dd26s WITH DEFAULT KEY.
DATA lt_table  TYPE temp7.
    TYPES temp8 TYPE STANDARD TABLE OF ty_s_dd26s WITH DEFAULT KEY.
DATA lt_part   TYPE temp8.
    DATA lt_filter TYPE ty_t_filter_multi.
    DATA temp65 TYPE /z2ui5/cl_lock_context=>ty_s_filter_multi.
    DATA lv_where TYPE string.
    DATA temp66 TYPE string.
        DATA lv_tab TYPE string.
        DATA lv_tab_table TYPE string.
        DATA lv_in TYPE string.
        DATA lv_count TYPE i.
        DATA ls_view LIKE LINE OF lt_view.
          DATA temp67 TYPE string.
            DATA lv_where_table TYPE string.
        DATA x TYPE REF TO cx_root.
      DATA lv_found LIKE abap_false.
      DATA ls_table LIKE LINE OF lt_table.
        DATA temp68 TYPE /z2ui5/cl_lock_context=>ty_s_lock_object.
        DATA temp3 TYPE string.
        DATA temp4 TYPE string.
        DATA temp69 TYPE /z2ui5/cl_lock_context=>ty_s_lock_object.
        DATA temp5 TYPE string.

    x_raise_on_cloud( `lock_get_objects` ).

    CLEAR temp65.
    temp65-name = `VIEWNAME`.
    temp65-t_range = t_name.
    INSERT temp65 INTO TABLE lt_filter.
    lv_where = filter_get_sql_where( lt_filter ).
    IF lv_where IS INITIAL.
      temp66 = `AGGTYPE = 'E' AND AS4LOCAL = 'A'`.
    ELSE.
      temp66 = |( { lv_where } ) AND AGGTYPE = 'E' AND AS4LOCAL = 'A'|.
    ENDIF.
    lv_where = temp66.

    TRY.
        lv_tab = `DD25L`.
        IF max_rows > 0.
          SELECT viewname
            FROM (lv_tab) UP TO max_rows ROWS INTO CORRESPONDING FIELDS OF TABLE lt_view
            WHERE (lv_where)
            ORDER BY viewname.
        ELSE.
          SELECT viewname
            FROM (lv_tab) INTO CORRESPONDING FIELDS OF TABLE lt_view
            WHERE (lv_where)
            ORDER BY viewname.
        ENDIF.

        " the tables of the lock objects in one SELECT per 50 objects
        lv_tab_table = `DD26S`.
        lv_in = ``.
        lv_count = 0.
        LOOP AT lt_view INTO ls_view.
          IF lv_in IS INITIAL.
            temp67 = filter_sql_quote( ls_view-viewname ).
          ELSE.
            temp67 = |{ lv_in },{ filter_sql_quote( ls_view-viewname ) }|.
          ENDIF.
          lv_in = temp67.
          lv_count = lv_count + 1.
          IF lv_count = 50 OR sy-tabix = lines( lt_view ).
            lv_where_table = |VIEWNAME IN ({ lv_in }) AND AS4LOCAL = 'A'|.
            CLEAR lt_part.
            SELECT viewname tabname tabpos
              FROM (lv_tab_table) INTO CORRESPONDING FIELDS OF TABLE lt_part
              WHERE (lv_where_table)
              ORDER BY viewname tabpos.
            INSERT LINES OF lt_part INTO TABLE lt_table.
            CLEAR lv_in.
            lv_count = 0.
          ENDIF.
        ENDLOOP.
      CATCH cx_root INTO x.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val = x.
    ENDTRY.

    SORT lt_table BY viewname tabpos.
    LOOP AT lt_view INTO ls_view.
      lv_found = abap_false.
      LOOP AT lt_table INTO ls_table WHERE viewname = ls_view-viewname.
        CLEAR temp68.
        temp3 = ls_view-viewname.
        temp68-name = c_trim( temp3 ).
        temp4 = ls_table-tabname.
        temp68-tabname = c_trim( temp4 ).
        INSERT temp68 INTO TABLE result.
        lv_found = abap_true.
      ENDLOOP.
      IF lv_found = abap_false.
        CLEAR temp69.
        temp5 = ls_view-viewname.
        temp69-name = c_trim( temp5 ).
        INSERT temp69 INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD sys_get_clients.

    TYPES:
      BEGIN OF ty_s_t000,
        mandt TYPE c LENGTH 3,
        mtext TYPE c LENGTH 25,
      END OF ty_s_t000.
    TYPES temp9 TYPE STANDARD TABLE OF ty_s_t000 WITH DEFAULT KEY.
DATA lt_t000 TYPE temp9.
      DATA temp70 TYPE /z2ui5/cl_lock_context=>ty_s_client.
        DATA lv_tab TYPE string.
        DATA x TYPE REF TO cx_root.
    DATA ls_t000 LIKE LINE OF lt_t000.
      DATA temp71 TYPE /z2ui5/cl_lock_context=>ty_s_client.
      DATA temp6 TYPE string.

    " one client to a tenant, and T000 is not released
    IF check_abap_cloud( ) = abap_true.
      CLEAR temp70.
      temp70-client = sy-mandt.
      INSERT temp70 INTO TABLE result.
      RETURN.
    ENDIF.

    TRY.
        lv_tab = `T000`.
        SELECT mandt mtext
          FROM (lv_tab) INTO CORRESPONDING FIELDS OF TABLE lt_t000
          ORDER BY mandt.
      CATCH cx_root INTO x.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val = x.
    ENDTRY.

    LOOP AT lt_t000 INTO ls_t000.
      CLEAR temp71.
      temp71-client = ls_t000-mandt.
      temp6 = ls_t000-mtext.
      temp71-text = c_trim( temp6 ).
      INSERT temp71 INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD user_get_list.

    TYPES:
      BEGIN OF ty_s_usr02,
        bname TYPE c LENGTH 12,
        gltgv TYPE d,
        gltgb TYPE d,
        uflag TYPE i,
      END OF ty_s_usr02.
    TYPES:
      BEGIN OF ty_s_addr,
        bname      TYPE c LENGTH 12,
        name_textc TYPE c LENGTH 80,
      END OF ty_s_addr.
    TYPES temp10 TYPE STANDARD TABLE OF ty_s_usr02 WITH DEFAULT KEY.
DATA lt_usr02  TYPE temp10.
    TYPES temp11 TYPE STANDARD TABLE OF ty_s_addr WITH DEFAULT KEY.
DATA lt_addr   TYPE temp11.
    TYPES temp12 TYPE STANDARD TABLE OF ty_s_addr WITH DEFAULT KEY.
DATA lt_part   TYPE temp12.
    DATA lt_filter TYPE ty_t_filter_multi.
    DATA temp72 TYPE /z2ui5/cl_lock_context=>ty_s_filter_multi.
    DATA lv_where TYPE string.
      DATA temp73 TYPE string.
        DATA lv_tab TYPE string.
        DATA temp74 TYPE i.
        DATA lv_rows LIKE temp74.
        DATA x TYPE REF TO cx_root.
      DATA lv_first_out TYPE i.
        DATA lv_tab_addr TYPE string.
        DATA lv_in TYPE string.
        DATA lv_count TYPE i.
        DATA ls_usr02 LIKE LINE OF lt_usr02.
          DATA temp75 TYPE string.
            DATA lv_where_addr TYPE string.
    FIELD-SYMBOLS <addr> LIKE LINE OF lt_addr.
      DATA temp76 TYPE ty_s_user.
      DATA temp7 TYPE string.
      DATA ls_user LIKE temp76.
        DATA temp77 TYPE string.

    x_raise_on_cloud( `user_get_list` ).

    CLEAR temp72.
    temp72-name = `BNAME`.
    temp72-t_range = t_name.
    INSERT temp72 INTO TABLE lt_filter.
    lv_where = filter_get_sql_where( lt_filter ).
    IF only_valid = abap_true.
      " not locked (UFLAG 0) - the validity is checked below, an empty
      " date there means no limit
      IF lv_where IS INITIAL.
        temp73 = `UFLAG = 0`.
      ELSE.
        temp73 = |( { lv_where } ) AND UFLAG = 0|.
      ENDIF.
      lv_where = temp73.
    ENDIF.

    TRY.
        lv_tab = `USR02`.
        " the validity filters after the SELECT: read a few more rows so the
        " list still has max_rows where some are out of their validity
        IF max_rows > 0 AND only_valid = abap_true.
          temp74 = max_rows * 2.
        ELSE.
          temp74 = max_rows.
        ENDIF.
        lv_rows = temp74.
        IF lv_rows > 0.
          SELECT bname gltgv gltgb uflag
            FROM (lv_tab) UP TO lv_rows ROWS INTO CORRESPONDING FIELDS OF TABLE lt_usr02
            WHERE (lv_where)
            ORDER BY bname.
        ELSE.
          SELECT bname gltgv gltgb uflag
            FROM (lv_tab) INTO CORRESPONDING FIELDS OF TABLE lt_usr02
            WHERE (lv_where)
            ORDER BY bname.
        ENDIF.
      CATCH cx_root INTO x.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val = x.
    ENDTRY.

    IF only_valid = abap_true.
      DELETE lt_usr02 WHERE ( gltgv IS NOT INITIAL AND gltgv > sy-datum )
                         OR ( gltgb IS NOT INITIAL AND gltgb < sy-datum ).
    ENDIF.
    IF max_rows > 0 AND lines( lt_usr02 ) > max_rows.
      lv_first_out = max_rows + 1.
      DELETE lt_usr02 FROM lv_first_out.
    ENDIF.

    " the full names in one SELECT per 50 users - a user without an address
    " keeps an empty name
    TRY.
        lv_tab_addr = `USER_ADDR`.
        lv_in = ``.
        lv_count = 0.
        LOOP AT lt_usr02 INTO ls_usr02.
          IF lv_in IS INITIAL.
            temp75 = filter_sql_quote( ls_usr02-bname ).
          ELSE.
            temp75 = |{ lv_in },{ filter_sql_quote( ls_usr02-bname ) }|.
          ENDIF.
          lv_in = temp75.
          lv_count = lv_count + 1.
          IF lv_count = 50 OR sy-tabix = lines( lt_usr02 ).
            lv_where_addr = |BNAME IN ({ lv_in })|.
            CLEAR lt_part.
            SELECT bname name_textc
              FROM (lv_tab_addr) INTO CORRESPONDING FIELDS OF TABLE lt_part
              WHERE (lv_where_addr)
              ORDER BY bname.
            INSERT LINES OF lt_part INTO TABLE lt_addr.
            CLEAR lv_in.
            lv_count = 0.
          ENDIF.
        ENDLOOP.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    LOOP AT lt_usr02 INTO ls_usr02.
      CLEAR temp76.
      temp7 = ls_usr02-bname.
      temp76-name = c_trim( temp7 ).
      ls_user = temp76.
      UNASSIGN <addr>.
      READ TABLE lt_addr WITH KEY bname = ls_usr02-bname ASSIGNING <addr>.
      IF <addr> IS ASSIGNED.
        temp77 = <addr>-name_textc.
        ls_user-full_name = c_trim( temp77 ).
      ENDIF.
      INSERT ls_user INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD job_event_raise.

    DATA lv_eventid   TYPE c LENGTH 32.
    DATA lv_eventparm TYPE c LENGTH 64.
    DATA lv_fm        TYPE string.
        DATA lv_subrc LIKE sy-subrc.
        DATA x TYPE REF TO cx_root.

    x_raise_on_cloud( `job_event_raise` ).

    lv_eventid   = c_trim_upper( eventid ).
    lv_eventparm = param.
    IF lv_eventid IS INITIAL.
      RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
        EXPORTING
          val = `job_event_raise: no event`.
    ENDIF.

    TRY.
        lv_fm = `BP_EVENT_RAISE`.
        CALL FUNCTION lv_fm
          EXPORTING
            eventid                = lv_eventid
            eventparm              = lv_eventparm
          EXCEPTIONS
            bad_eventid            = 1
            eventid_does_not_exist = 2
            eventid_missing        = 3
            raise_failed           = 4
            error_message          = 5
            OTHERS                 = 6.
        lv_subrc = sy-subrc.
      CATCH cx_root INTO x.
        RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
          EXPORTING
            val = x.
    ENDTRY.
    IF lv_subrc <> 0.
      RAISE EXCEPTION TYPE /z2ui5/cx_lock_error
        EXPORTING
          val = |job_event_raise: { lv_eventid } could not be raised (sy-subrc { lv_subrc })|.
    ENDIF.

  ENDMETHOD.

  METHOD lang_iso_to_sap.

    " ISO 639-1 codes are case-insensitive, the SAP key comes back as T002
    " or the map has it
    DATA lv_iso TYPE string.
    TYPES temp13 TYPE STANDARD TABLE OF string WITH DEFAULT KEY.
DATA lt_pairs TYPE temp13.
    DATA lv_pair LIKE LINE OF lt_pairs.
      DATA lv_key TYPE string.
      DATA lv_map_iso TYPE string.
        DATA lv_laiso TYPE string.
          DATA lv_view TYPE string.
          DATA lv_tab TYPE string.
    lv_iso = to_lower( c_trim( val ) ).

    SPLIT cv_lang_map AT `;` INTO TABLE lt_pairs.
    LOOP AT lt_pairs INTO lv_pair.
      SPLIT lv_pair AT `:` INTO lv_key lv_map_iso.
      IF lv_map_iso = lv_iso.
        result = lv_key.
        RETURN.
      ENDIF.
    ENDLOOP.

    TRY.
        lv_laiso = to_upper( lv_iso ).
        " the released view on ABAP Cloud, where T002 cannot be read
        IF check_abap_cloud( ) = abap_true.
          lv_view = `I_LANGUAGE`.
          SELECT SINGLE language FROM (lv_view) INTO result WHERE languageisocode = lv_laiso.
        ELSE.
          lv_tab = `T002`.
          SELECT SINGLE spras FROM (lv_tab) INTO result WHERE laiso = lv_laiso.
        ENDIF.
        IF sy-subrc <> 0.
          CLEAR result.
        ENDIF.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD sys_langu.

    " a two-letter ISO code (EN, DE) becomes the one-letter SAP key
    DATA temp78 TYPE string.
    DATA lv_val TYPE string.
    temp78 = val.
    lv_val = c_trim( temp78 ).
    IF strlen( lv_val ) = 2.
      result = lang_iso_to_sap( lv_val ).
    ELSE.
      result = lv_val.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
