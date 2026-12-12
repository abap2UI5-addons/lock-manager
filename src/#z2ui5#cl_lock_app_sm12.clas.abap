"! Superseded by the lock tool of app-system-cockpit,
"! z2ui5_cl_asc_app_lock - kept for a transition period.
CLASS /z2ui5/cl_lock_app_sm12 DEFINITION
  PUBLIC.

  PUBLIC SECTION.
    INTERFACES /z2ui5/if_app.

    " Filter inputs (bound to UI inputs)
    DATA mv_lock_object TYPE seqg3-gname.
    DATA mv_user        TYPE seqg3-guname.
    DATA mv_client      TYPE sy-mandt.

    " Result table as the browser shows it - the SEQG3 fields + the selection
    " flag. It is bound, so it comes back from the browser on every roundtrip:
    " only its selection is read, the entries to delete come from
    " mt_locks_read, the server-side copy of what lock_read returned.
    TYPES:
      BEGIN OF ty_lock_row,
        selkz   TYPE abap_bool,
        gname   TYPE seqg3-gname,
        garg    TYPE seqg3-garg,
        guname  TYPE seqg3-guname,
        gmode   TYPE seqg3-gmode,
        gclient TYPE seqg3-gclient,
        gtdate  TYPE seqg3-gtdate,
        gttime  TYPE seqg3-gttime,
      END OF ty_lock_row,
      ty_lock_rows TYPE STANDARD TABLE OF ty_lock_row WITH DEFAULT KEY.

    DATA mt_locks TYPE ty_lock_rows.

    " Suggestion data for value helps
    TYPES:
      BEGIN OF ty_suggestion,
        value TYPE string,
        descr TYPE string,
      END OF ty_suggestion,
      ty_suggestions TYPE STANDARD TABLE OF ty_suggestion WITH DEFAULT KEY.

    DATA mt_lock_objects TYPE ty_suggestions.
    DATA mt_users        TYPE ty_suggestions.
    DATA mt_clients      TYPE ty_suggestions.

  PROTECTED SECTION.
    "! the most lock entries a search shows - the list is bound, so every
    "! row goes to the browser and into the draft on each roundtrip
    CONSTANTS c_max_locks TYPE i VALUE 1000.

    DATA mo_client TYPE REF TO /z2ui5/if_client.

    "! the lock entries of the last search as lock_read returned them, row by
    "! row in the order of mt_locks - not public, so never bound: never sent
    "! to the browser and never taken from it. ENQUE_DELETE identifies an
    "! entry by its owner (GUSR/GUSRVB), which only this copy carries.
    DATA mt_locks_read TYPE /z2ui5/cl_lock_context=>ty_t_lock.

    METHODS view_display.
    METHODS show_delete_confirm.
    METHODS on_search.
    METHODS on_delete.
    METHODS load_suggestions.
    METHODS check_auth_display
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS check_auth_admin
      RETURNING VALUE(rv_ok) TYPE abap_bool.

  PRIVATE SECTION.
ENDCLASS.


CLASS /z2ui5/cl_lock_app_sm12 IMPLEMENTATION.

  METHOD /z2ui5/if_app~main.

    me->mo_client = client.

    IF client->check_on_init( ) IS NOT INITIAL.
      mv_client = sy-mandt.
      " the suggestions list users, clients and lock tables - only for whoever
      " may display lock entries at all
      IF check_auth_display( ) = abap_true.
        load_suggestions( ).
      ENDIF.
      view_display( ).
      RETURN.
    ENDIF.

    " a restored draft (bookmark, browser Back/Forward) - draw the screen again
    IF client->check_on_navigated( ) IS NOT INITIAL.
      view_display( ).
      RETURN.
    ENDIF.

    IF client->check_on_event( `BUTTON_SEARCH` ) IS NOT INITIAL.
      on_search( ).
      RETURN.
    ENDIF.

    IF client->check_on_event( `BUTTON_DELETE` ) IS NOT INITIAL.
      show_delete_confirm( ).
      RETURN.
    ENDIF.

    IF client->check_on_event( `CONFIRM_DELETE` ) IS NOT INITIAL.
      client->popup_destroy( ).
      on_delete( ).
    ENDIF.

  ENDMETHOD.


  METHOD show_delete_confirm.

    DATA lv_count TYPE i.
    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    LOOP AT mt_locks TRANSPORTING NO FIELDS WHERE selkz = abap_true.
      lv_count = lv_count + 1.
    ENDLOOP.

    IF lv_count = 0.
      mo_client->message_toast_display( `No locks selected.` ).
      RETURN.
    ENDIF.

    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns` v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).
    popup = popup->ele( `Dialog`
        )->a( n = `title` v = `Confirm Delete`
        )->a( n = `type` v = `Message`
        )->a( n = `contentWidth` v = `25rem` ).

    popup->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMargin`
        )->tag( `Text`
            )->a( n = `text` t = |Are you sure you want to delete { lv_count } selected lock(s)? This action cannot be undone.| ).

    " beginButton/endButton, not footer: Dialog has the footer aggregation
    " from UI5 1.110 on only, and below that the dialog had no buttons at all
    popup->ele( `beginButton`
        )->tag( `Button`
            )->a( n = `text` v = `Delete`
            )->a( n = `press` v = mo_client->_event( `CONFIRM_DELETE` )
            )->a( n = `type` v = `Reject` ).
    popup->ele( `endButton`
        )->tag( `Button`
            )->a( n = `text` v = `Cancel`
            )->a( n = `press` v = mo_client->follow_up_action( mo_client->cs_event-popup_close ) ).

    mo_client->popup_display( popup->stringify( ) ).

  ENDMETHOD.


  METHOD on_search.
        DATA lt_locks TYPE /z2ui5/cl_lock_context=>ty_t_lock.
    DATA ls_lock LIKE LINE OF lt_locks.
    DATA temp1 TYPE /z2ui5/cl_lock_app_sm12=>ty_lock_rows.
    DATA ls_read LIKE LINE OF mt_locks_read.
      DATA temp2 LIKE LINE OF temp1.

    IF check_auth_display( ) = abap_false.
      mo_client->message_box_display(
        text = `You are not authorized to display lock entries (S_ADMI_FCD = ENQ).`
        type = `error` ).
      RETURN.
    ENDIF.

    CLEAR mt_locks.
    CLEAR mt_locks_read.
    TRY.
        lt_locks = /z2ui5/cl_lock_context=>lock_read(
          lock_object = mv_lock_object
          user        = mv_user
          client      = mv_client ).
      CATCH cx_root.
        mo_client->message_box_display(
          text = `Could not read lock table (ENQUEUE_READ failed).`
          type = `error` ).
        RETURN.
    ENDTRY.

    LOOP AT lt_locks INTO ls_lock TO c_max_locks.
      INSERT ls_lock INTO TABLE mt_locks_read.
    ENDLOOP.

    CLEAR temp1.
    LOOP AT mt_locks_read INTO ls_read.
      temp2-gname = ls_read-lock_object.
      temp2-garg = ls_read-argument.
      temp2-guname = ls_read-user.
      temp2-gmode = ls_read-mode.
      temp2-gclient = ls_read-client.
      temp2-gtdate = ls_read-date.
      temp2-gttime = ls_read-time.
      INSERT temp2 INTO TABLE temp1.
    ENDLOOP.
    mt_locks = temp1.

    IF lines( lt_locks ) > c_max_locks.
      mo_client->message_box_display(
        text = |{ lines( lt_locks ) } locks match the filter, only the first { c_max_locks } are shown. Refine the filter (lock object, user, client).|
        type = `warning` ).
      RETURN.
    ENDIF.

    mo_client->message_toast_display( |Found { lines( mt_locks ) } lock(s).| ).

  ENDMETHOD.


  METHOD on_delete.
    DATA lt_lock TYPE /z2ui5/cl_lock_context=>ty_t_lock.
    TYPES temp1 TYPE STANDARD TABLE OF i WITH DEFAULT KEY.
DATA lt_index TYPE temp1.
      DATA lv_index LIKE sy-tabix.
      DATA ls_lock TYPE /z2ui5/cl_lock_context=>ty_s_lock.

    IF check_auth_admin( ) = abap_false.
      mo_client->message_box_display(
        text = `You are not authorized to delete lock entries (S_ADMI_FCD = ENQA).`
        type = `error` ).
      RETURN.
    ENDIF.

    " the browser sends mt_locks back with every roundtrip; a list that no
    " longer has the rows of the last search cannot say which entries the
    " user selected
    IF lines( mt_locks ) <> lines( mt_locks_read ).
      mo_client->message_box_display(
        text = `The lock list changed - search again, then select the locks to delete.`
        type = `error` ).
      RETURN.
    ENDIF.

    " only the positions of the selected rows come from the browser, the
    " entries themselves from the server-side copy

    LOOP AT mt_locks TRANSPORTING NO FIELDS WHERE selkz = abap_true.
      lv_index = sy-tabix.
      " highest position first, so a deletion below keeps the next valid
      INSERT lv_index INTO lt_index INDEX 1.
      READ TABLE mt_locks_read INDEX lv_index INTO ls_lock.
      INSERT ls_lock INTO TABLE lt_lock.
    ENDLOOP.

    IF lt_lock IS INITIAL.
      mo_client->message_toast_display( `No locks selected.` ).
      RETURN.
    ENDIF.

    IF /z2ui5/cl_lock_context=>lock_delete_entries( lt_lock ) = abap_false.
      mo_client->message_box_display(
        text = `Lock deletion failed.`
        type = `error` ).
      RETURN.
    ENDIF.

    LOOP AT lt_index INTO lv_index.
      DELETE mt_locks INDEX lv_index.
      DELETE mt_locks_read INDEX lv_index.
    ENDLOOP.
    mo_client->message_toast_display( |{ lines( lt_lock ) } lock(s) deleted.| ).

  ENDMETHOD.


  METHOD check_auth_display.

    " S_ADMI_FCD has no ACTVT - the empty activity checks the field alone.
    " ENQA implicitly grants display rights too.
    DATA temp1 TYPE xsdboolean.
    temp1 = boolc( /z2ui5/cl_lock_context=>auth_check( object = `S_ADMI_FCD`
field = `S_ADMI_FCD`
value = `ENQ`
activity = `` ) = abap_true
OR check_auth_admin( ) = abap_true ).
    rv_ok = temp1.

  ENDMETHOD.


  METHOD check_auth_admin.

    rv_ok = /z2ui5/cl_lock_context=>auth_check( object   = `S_ADMI_FCD`
                                               field    = `S_ADMI_FCD`
                                               value    = `ENQA`
                                               activity = `` ).

  ENDMETHOD.


  METHOD load_suggestions.
        DATA lt_objects TYPE /z2ui5/cl_lock_context=>ty_t_lock_object.
        DATA ls_object LIKE LINE OF lt_objects.
          DATA temp3 TYPE /z2ui5/cl_lock_app_sm12=>ty_suggestion.
        DATA temp4 TYPE /z2ui5/cl_lock_app_sm12=>ty_suggestions.
        DATA temp1 TYPE /z2ui5/cl_lock_context=>ty_t_client.
        DATA ls_client LIKE LINE OF temp1.
          DATA temp5 LIKE LINE OF temp4.
        DATA temp6 TYPE /z2ui5/cl_lock_app_sm12=>ty_suggestions.
        DATA temp2 TYPE /z2ui5/cl_lock_context=>ty_t_user.
        DATA ls_user LIKE LINE OF temp2.
          DATA temp7 LIKE LINE OF temp6.

    CLEAR mt_lock_objects.
    CLEAR mt_clients.
    CLEAR mt_users.

    " the tables of the lock objects (e.g. MARA, VBAK) - SEQG3-GNAME, which
    " the lock object filter compares with, is the table name
    TRY.
        lt_objects = /z2ui5/cl_lock_context=>lock_get_objects( max_rows = 500 ).
        LOOP AT lt_objects INTO ls_object WHERE tabname IS NOT INITIAL.
          CLEAR temp3.
          temp3-value = ls_object-tabname.
          temp3-descr = ls_object-name.
          INSERT temp3 INTO TABLE mt_lock_objects.
        ENDLOOP.
        SORT mt_lock_objects BY value descr.
        DELETE ADJACENT DUPLICATES FROM mt_lock_objects COMPARING value descr.
      CATCH /z2ui5/cx_lock_error.
        " a suggestion list stays empty - the filter works without it
        CLEAR mt_lock_objects.
    ENDTRY.

    TRY.
        CLEAR temp4.
        temp1 = /z2ui5/cl_lock_context=>sys_get_clients( ).
        LOOP AT temp1 INTO ls_client.
          temp5-value = ls_client-client.
          temp5-descr = ls_client-text.
          INSERT temp5 INTO TABLE temp4.
        ENDLOOP.
        mt_clients = temp4.
      CATCH /z2ui5/cx_lock_error.
        CLEAR mt_clients.
    ENDTRY.

    " users that can log on (not locked, within their validity)
    TRY.
        CLEAR temp6.
        temp2 = /z2ui5/cl_lock_context=>user_get_list( max_rows = 200 ).
        LOOP AT temp2 INTO ls_user.
          temp7-value = ls_user-name.
          temp7-descr = ls_user-full_name.
          INSERT temp7 INTO TABLE temp6.
        ENDLOOP.
        mt_users = temp6.
      CATCH /z2ui5/cx_lock_error.
        CLEAR mt_users.
    ENDTRY.

  ENDMETHOD.


  METHOD view_display.

    DATA view TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA page TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA form TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA tab TYPE REF TO /z2ui5/cl_ui5_view_builder.
    view = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns` v = `sap.m`
            )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
            )->a( n = `xmlns:core` v = `sap.ui.core`
            )->a( n = `xmlns:form` v = `sap.ui.layout.form`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height` v = `100%` ).

    page = view->ele( `Shell`
        )->ele( `Page`
            )->a( n = `title` v = `Lock Manager (SM12)`
            )->a( n = `navButtonPress` v = mo_client->_event_nav_app_leave( )
            )->a( n = `showNavButton` b = mo_client->check_app_prev_stack( ) ).

    " ----- Filter form -----
    form = page->ele( n = `SimpleForm` ns = `form`
        )->a( n = `title` v = `Filter`
        )->a( n = `editable` b = abap_true
        )->ele( n = `content` ns = `form` ).

    " Lock Object with suggestions (table names from lock objects)
    form->tag( `Label`
        )->a( n = `text` v = `Lock Object`
        )->ele( `Input`
            )->a( n = `value` v = mo_client->_bind( mv_lock_object )
            )->a( n = `submit` v = mo_client->_event( `BUTTON_SEARCH` )
            )->a( n = `suggestionItems` v = mo_client->_bind( mt_lock_objects )
            )->a( n = `showSuggestion` b = abap_true
            )->ele( `suggestionItems`
                )->tag( n = `ListItem` ns = `core`
                    )->a( n = `text` v = `{VALUE}`
                    )->a( n = `additionalText` v = `{DESCR}` ).

    " ABAP User with suggestions
    form->tag( `Label`
        )->a( n = `text` v = `ABAP User`
        )->ele( `Input`
            )->a( n = `value` v = mo_client->_bind( mv_user )
            )->a( n = `submit` v = mo_client->_event( `BUTTON_SEARCH` )
            )->a( n = `suggestionItems` v = mo_client->_bind( mt_users )
            )->a( n = `showSuggestion` b = abap_true
            )->ele( `suggestionItems`
                )->tag( n = `ListItem` ns = `core`
                    )->a( n = `text` v = `{VALUE}`
                    )->a( n = `additionalText` v = `{DESCR}` ).

    " Client with suggestions
    form->tag( `Label`
        )->a( n = `text` v = `Client`
        )->ele( `Input`
            )->a( n = `value` v = mo_client->_bind( mv_client )
            )->a( n = `submit` v = mo_client->_event( `BUTTON_SEARCH` )
            )->a( n = `suggestionItems` v = mo_client->_bind( mt_clients )
            )->a( n = `showSuggestion` b = abap_true
            )->ele( `suggestionItems`
                )->tag( n = `ListItem` ns = `core`
                    )->a( n = `text` v = `{VALUE}`
                    )->a( n = `additionalText` v = `{DESCR}` ).

    form->tag( `Button`
        )->a( n = `text` v = `Search`
        )->a( n = `press` v = mo_client->_event( `BUTTON_SEARCH` )
        )->a( n = `type` v = `Emphasized` ).

    " ----- Results table with multi-select -----
    tab = page->ele( `Table`
        )->a( n = `items` v = |\{path: '{ mo_client->_bind_path( mt_locks ) }', templateShareable: false\}|
        )->a( n = `mode` v = `MultiSelect`
        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`
                )->tag( `Title`
                    )->a( n = `text` v = `Lock Entries`
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `icon` v = `sap-icon://delete`
                    )->a( n = `text` v = `Delete Selected`
                    )->a( n = `press` v = mo_client->_event( `BUTTON_DELETE` )
                    )->a( n = `type` v = `Reject`
            )->end(
        )->end( ).

    tab->ele( `columns`
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text` v = `Lock Object`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text` v = `Argument`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text` v = `User`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text` v = `Mode`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text` v = `Client`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text` v = `Date`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text` v = `Time` ).

    tab->ele( `items`
        )->ele( `ColumnListItem`
            )->a( n = `selected` v = `{SELKZ}`
            )->ele( `cells`
                )->tag( `Text`
                    )->a( n = `text` v = `{GNAME}`
                )->tag( `Text`
                    )->a( n = `text` v = `{GARG}`
                )->tag( `Text`
                    )->a( n = `text` v = `{GUNAME}`
                )->tag( `Text`
                    )->a( n = `text` v = `{GMODE}`
                )->tag( `Text`
                    )->a( n = `text` v = `{GCLIENT}`
                )->tag( `Text`
                    )->a( n = `text` v = `{GTDATE}`
                )->tag( `Text`
                    )->a( n = `text` v = `{GTTIME}` ).

    mo_client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
