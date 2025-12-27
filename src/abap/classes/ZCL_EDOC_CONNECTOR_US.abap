*&---------------------------------------------------------------------*
*& Class ZCL_EDOC_CONNECTOR_US
*&---------------------------------------------------------------------*
*& BAdI Implementation for EDOC_INTERFACE_CONNECTOR
*& Purpose: Dynamic interface type determination for US e-invoicing
*&---------------------------------------------------------------------*
CLASS zcl_edoc_connector_us DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_edoc_interface_connector.

  PRIVATE SECTION.
    METHODS:
      get_customer_format
        IMPORTING
          iv_customer      TYPE kunnr
        RETURNING
          VALUE(rv_format) TYPE string,

      get_company_identifiers
        IMPORTING
          iv_company_code TYPE bukrs
        EXPORTING
          ev_ein          TYPE string
          ev_duns         TYPE string
          ev_gln          TYPE string,

      get_trading_partner_endpoint
        IMPORTING
          iv_customer         TYPE kunnr
          iv_interface_type   TYPE string
        RETURNING
          VALUE(rv_endpoint)  TYPE string,

      log_interface_determination
        IMPORTING
          iv_company_code   TYPE bukrs
          iv_partner        TYPE bu_partner
          iv_interface_type TYPE string.

ENDCLASS.

CLASS zcl_edoc_connector_us IMPLEMENTATION.

  METHOD if_edoc_interface_connector~determine_interface_type.
    "*---------------------------------------------------------------------*
    "* Determine which e-invoice format to use based on:
    "* - Customer preferences (from custom table)
    "* - Company code country
    "* - Trading partner requirements
    "*---------------------------------------------------------------------*

    DATA: lv_customer_format TYPE string,
          lv_country         TYPE land1,
          lv_partner_network TYPE string.

    " Get customer's preferred e-invoice format
    lv_customer_format = get_customer_format( iv_partner ).

    " Get company code country
    SELECT SINGLE land1 FROM t001
      INTO lv_country
      WHERE bukrs = iv_company_code.

    " Determine interface type based on country and customer preference
    IF lv_country = 'US'.
      CASE lv_customer_format.
        WHEN 'DBNA' OR 'DBNALLIANCE'.
          " DBNAlliance - US market standard
          ev_interface_type = 'UBL_DBNA_2_3'.

        WHEN 'PEPPOL'.
          " Peppol BIS Billing 3.0
          ev_interface_type = 'UBL_PEPPOL_3_0'.

        WHEN 'ARIBA' OR 'SAP_BUSINESS_NETWORK'.
          " SAP Ariba Network (cXML)
          ev_interface_type = 'CXML_ARIBA'.

        WHEN 'EDI' OR 'X12'.
          " Traditional EDI X12 810
          ev_interface_type = 'EDI_810'.

        WHEN 'CUSTOM'.
          " Custom format - retrieve from customer master
          SELECT SINGLE zz_custom_format FROM zcust_einv_settings
            INTO ev_interface_type
            WHERE kunnr = iv_partner.

        WHEN OTHERS.
          " Default to DBNAlliance for US
          ev_interface_type = 'UBL_DBNA_2_3'.
      ENDCASE.

    ELSE.
      " Non-US companies - default to Peppol
      ev_interface_type = 'UBL_PEPPOL_3_0'.
    ENDIF.

    " Log the determination for audit purposes
    log_interface_determination(
      iv_company_code   = iv_company_code
      iv_partner        = iv_partner
      iv_interface_type = ev_interface_type ).

  ENDMETHOD.

  METHOD if_edoc_interface_connector~get_interface_parameters.
    "*---------------------------------------------------------------------*
    "* Provide interface-specific parameters like:
    "* - Sender ID and scheme
    "* - Endpoint URLs
    "* - Customization IDs
    "* - Profile IDs
    "*---------------------------------------------------------------------*

    DATA: lv_ein      TYPE string,
          lv_duns     TYPE string,
          lv_gln      TYPE string,
          lv_endpoint TYPE string.

    " Get company identifiers
    get_company_identifiers(
      EXPORTING
        iv_company_code = iv_company_code
      IMPORTING
        ev_ein  = lv_ein
        ev_duns = lv_duns
        ev_gln  = lv_gln ).

    " Set parameters based on interface type
    CASE iv_interface_type.

      WHEN 'UBL_DBNA_2_3'.
        " DBNAlliance parameters
        INSERT VALUE #( param_name = 'SENDER_ID_SCHEME'
                        param_value = 'EIN' ) INTO TABLE et_parameters.
        INSERT VALUE #( param_name = 'SENDER_ID'
                        param_value = lv_ein ) INTO TABLE et_parameters.
        INSERT VALUE #( param_name = 'ENDPOINT_SCHEME'
                        param_value = 'EIN' ) INTO TABLE et_parameters.
        INSERT VALUE #( param_name = 'CUSTOMIZATION_ID'
                        param_value = 'urn:cen.eu:en16931:2017#compliant#urn:fdc:peppol.eu:2017:poacc:billing:3.0' )
                INTO TABLE et_parameters.
        INSERT VALUE #( param_name = 'PROFILE_ID'
                        param_value = 'urn:fdc:peppol.eu:2017:poacc:billing:01:1.0' )
                INTO TABLE et_parameters.
        INSERT VALUE #( param_name = 'DOCUMENT_TYPE_CODE'
                        param_value = '380' ) INTO TABLE et_parameters.

      WHEN 'UBL_PEPPOL_3_0'.
        " Peppol parameters - prefer GLN if available, else DUNS
        IF lv_gln IS NOT INITIAL.
          INSERT VALUE #( param_name = 'SENDER_ID_SCHEME'
                          param_value = '0088' ) INTO TABLE et_parameters.
          INSERT VALUE #( param_name = 'SENDER_ID'
                          param_value = lv_gln ) INTO TABLE et_parameters.
        ELSEIF lv_duns IS NOT INITIAL.
          INSERT VALUE #( param_name = 'SENDER_ID_SCHEME'
                          param_value = '0060' ) INTO TABLE et_parameters.
          INSERT VALUE #( param_name = 'SENDER_ID'
                          param_value = lv_duns ) INTO TABLE et_parameters.
        ELSE.
          INSERT VALUE #( param_name = 'SENDER_ID_SCHEME'
                          param_value = 'EIN' ) INTO TABLE et_parameters.
          INSERT VALUE #( param_name = 'SENDER_ID'
                          param_value = lv_ein ) INTO TABLE et_parameters.
        ENDIF.

        INSERT VALUE #( param_name = 'CUSTOMIZATION_ID'
                        param_value = 'urn:cen.eu:en16931:2017#compliant#urn:fdc:peppol.eu:2017:poacc:billing:3.0' )
                INTO TABLE et_parameters.

      WHEN 'CXML_ARIBA'.
        " Ariba Network parameters
        INSERT VALUE #( param_name = 'NETWORK_ID'
                        param_value = 'AN' ) INTO TABLE et_parameters.
        INSERT VALUE #( param_name = 'FROM_DOMAIN'
                        param_value = 'NetworkId' ) INTO TABLE et_parameters.
        INSERT VALUE #( param_name = 'FROM_IDENTITY'
                        param_value = lv_duns ) INTO TABLE et_parameters.

        " Get trading partner endpoint
        lv_endpoint = get_trading_partner_endpoint(
          iv_customer       = iv_partner
          iv_interface_type = iv_interface_type ).

        INSERT VALUE #( param_name = 'ENDPOINT_URL'
                        param_value = lv_endpoint ) INTO TABLE et_parameters.

      WHEN 'EDI_810'.
        " EDI parameters
        INSERT VALUE #( param_name = 'SENDER_ISA_ID'
                        param_value = lv_duns ) INTO TABLE et_parameters.
        INSERT VALUE #( param_name = 'SENDER_ISA_QUALIFIER'
                        param_value = '01' ) INTO TABLE et_parameters.
        INSERT VALUE #( param_name = 'TRANSACTION_SET'
                        param_value = '810' ) INTO TABLE et_parameters.

    ENDCASE.

    " Add common parameters
    INSERT VALUE #( param_name = 'COMPANY_CODE'
                    param_value = iv_company_code ) INTO TABLE et_parameters.
    INSERT VALUE #( param_name = 'PARTNER_ID'
                    param_value = iv_partner ) INTO TABLE et_parameters.

  ENDMETHOD.

  METHOD if_edoc_interface_connector~process_before_extraction.
    "*---------------------------------------------------------------------*
    "* Pre-processing logic before data extraction
    "* Can be used to enrich data, validate, or modify source document
    "*---------------------------------------------------------------------*

    " Example: Add custom fields to eDocument
    " This can be extended based on specific requirements

    DATA: lv_payment_terms TYPE dzterm,
          lv_incoterms     TYPE inco1.

    " Get additional data from source document if needed
    IF iv_source_doc_type = 'VBRK'.
      " Billing document
      SELECT SINGLE zterm inco1
        FROM vbrk
        INTO (lv_payment_terms, lv_incoterms)
        WHERE vbeln = iv_source_doc_no.

      " Add to eDocument custom fields
      " Implementation depends on your eDocument structure
    ENDIF.

  ENDMETHOD.

  METHOD if_edoc_interface_connector~process_after_extraction.
    "*---------------------------------------------------------------------*
    "* Post-processing logic after data extraction
    "* Can be used to transform, enrich, or validate extracted data
    "*---------------------------------------------------------------------*

    " Example: Validate mandatory fields for US invoicing
    " Add US-specific validations

    DATA: lt_messages TYPE bapiret2_t.

    " Validate tax ID exists for US invoices
    IF line_exists( et_parameters[ param_name = 'SENDER_ID_SCHEME'
                                   param_value = 'EIN' ] ).
      " Additional US-specific validations
      " Add your validation logic here
    ENDIF.

  ENDMETHOD.

  METHOD get_customer_format.
    "*---------------------------------------------------------------------*
    "* Retrieve customer's preferred e-invoice format
    "* from custom configuration table
    "*---------------------------------------------------------------------*

    " Custom table: ZCUST_EINV_FORMAT
    " Fields: KUNNR (customer), FORMAT (preferred format)

    SELECT SINGLE format
      FROM zcust_einv_format
      INTO rv_format
      WHERE kunnr = iv_customer.

    IF sy-subrc <> 0.
      " Default to DBNAlliance if no preference found
      rv_format = 'DBNA'.
    ENDIF.

  ENDMETHOD.

  METHOD get_company_identifiers.
    "*---------------------------------------------------------------------*
    "* Retrieve company identifiers (EIN, DUNS, GLN)
    "* from custom configuration table
    "*---------------------------------------------------------------------*

    " Custom table: ZCOMP_IDENTIFIERS
    " Fields: BUKRS, EIN, DUNS, GLN

    SELECT SINGLE ein duns gln
      FROM zcomp_identifiers
      INTO (ev_ein, ev_duns, ev_gln)
      WHERE bukrs = iv_company_code.

    IF sy-subrc <> 0.
      " Fallback: Try to get from company code master data
      " This is an example - adjust based on your data model
      SELECT SINGLE stcd1 FROM t001
        INTO ev_ein
        WHERE bukrs = iv_company_code.
    ENDIF.

  ENDMETHOD.

  METHOD get_trading_partner_endpoint.
    "*---------------------------------------------------------------------*
    "* Get trading partner endpoint URL based on network type
    "*---------------------------------------------------------------------*

    " Custom table: ZCUST_TP_ENDPOINT
    " Fields: KUNNR, INTERFACE_TYPE, ENDPOINT_URL

    SELECT SINGLE endpoint_url
      FROM zcust_tp_endpoint
      INTO rv_endpoint
      WHERE kunnr = iv_customer
        AND interface_type = iv_interface_type.

    IF sy-subrc <> 0.
      " Use default endpoint based on interface type
      CASE iv_interface_type.
        WHEN 'CXML_ARIBA'.
          rv_endpoint = 'https://service.ariba.com'.
        WHEN 'UBL_DBNA_2_3'.
          rv_endpoint = 'https://access-point.dbnalliance.network'.
        WHEN OTHERS.
          rv_endpoint = ''.
      ENDCASE.
    ENDIF.

  ENDMETHOD.

  METHOD log_interface_determination.
    "*---------------------------------------------------------------------*
    "* Log interface type determination for audit trail
    "*---------------------------------------------------------------------*

    DATA: ls_log TYPE zedoc_interface_log.

    ls_log-bukrs = iv_company_code.
    ls_log-partner = iv_partner.
    ls_log-interface_type = iv_interface_type.
    ls_log-created_by = sy-uname.
    ls_log-created_date = sy-datum.
    ls_log-created_time = sy-uzeit.

    " Insert into custom log table
    INSERT zedoc_interface_log FROM ls_log.

  ENDMETHOD.

ENDCLASS.
