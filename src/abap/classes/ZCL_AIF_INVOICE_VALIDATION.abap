*&---------------------------------------------------------------------*
*& Class ZCL_AIF_INVOICE_VALIDATION
*&---------------------------------------------------------------------*
*& AIF Validation Class for E-Invoice Processing
*& Purpose: Comprehensive validation for US e-invoicing requirements
*&---------------------------------------------------------------------*
CLASS zcl_aif_invoice_validation DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_aif_engine_check.

  PRIVATE SECTION.
    METHODS:
      validate_tax_calculation
        IMPORTING
          is_invoice  TYPE /edoc/s_invoice_out
        EXPORTING
          et_messages TYPE bapiret2_t,

      validate_customer_credit_limit
        IMPORTING
          is_invoice  TYPE /edoc/s_invoice_out
        EXPORTING
          et_messages TYPE bapiret2_t,

      validate_us_tax_requirements
        IMPORTING
          is_invoice  TYPE /edoc/s_invoice_out
        EXPORTING
          et_messages TYPE bapiret2_t,

      validate_mandatory_fields
        IMPORTING
          is_invoice  TYPE /edoc/s_invoice_out
        EXPORTING
          et_messages TYPE bapiret2_t,

      validate_format_compliance
        IMPORTING
          is_invoice      TYPE /edoc/s_invoice_out
          iv_format_type  TYPE string
        EXPORTING
          et_messages     TYPE bapiret2_t,

      validate_line_items
        IMPORTING
          is_invoice  TYPE /edoc/s_invoice_out
        EXPORTING
          et_messages TYPE bapiret2_t,

      validate_payment_terms
        IMPORTING
          is_invoice  TYPE /edoc/s_invoice_out
        EXPORTING
          et_messages TYPE bapiret2_t.

ENDCLASS.

CLASS zcl_aif_invoice_validation IMPLEMENTATION.

  METHOD if_aif_engine_check~check.
    "*---------------------------------------------------------------------*
    "* Main validation method called by AIF
    "* Performs comprehensive validation checks
    "*---------------------------------------------------------------------*

    DATA: ls_invoice TYPE /edoc/s_invoice_out,
          lt_messages TYPE bapiret2_t,
          lv_format_type TYPE string.

    " Get invoice data from AIF working area
    ls_invoice = is_data.

    " Get format type from parameters (if available)
    TRY.
        lv_format_type = is_parameters-format_type.
      CATCH cx_root.
        lv_format_type = 'UBL'.
    ENDTRY.

    " Perform all validations
    validate_mandatory_fields(
      EXPORTING is_invoice = ls_invoice
      IMPORTING et_messages = lt_messages ).
    APPEND LINES OF lt_messages TO ct_return.
    CLEAR lt_messages.

    validate_tax_calculation(
      EXPORTING is_invoice = ls_invoice
      IMPORTING et_messages = lt_messages ).
    APPEND LINES OF lt_messages TO ct_return.
    CLEAR lt_messages.

    validate_customer_credit_limit(
      EXPORTING is_invoice = ls_invoice
      IMPORTING et_messages = lt_messages ).
    APPEND LINES OF lt_messages TO ct_return.
    CLEAR lt_messages.

    validate_us_tax_requirements(
      EXPORTING is_invoice = ls_invoice
      IMPORTING et_messages = lt_messages ).
    APPEND LINES OF lt_messages TO ct_return.
    CLEAR lt_messages.

    validate_line_items(
      EXPORTING is_invoice = ls_invoice
      IMPORTING et_messages = lt_messages ).
    APPEND LINES OF lt_messages TO ct_return.
    CLEAR lt_messages.

    validate_payment_terms(
      EXPORTING is_invoice = ls_invoice
      IMPORTING et_messages = lt_messages ).
    APPEND LINES OF lt_messages TO ct_return.
    CLEAR lt_messages.

    validate_format_compliance(
      EXPORTING
        is_invoice = ls_invoice
        iv_format_type = lv_format_type
      IMPORTING
        et_messages = lt_messages ).
    APPEND LINES OF lt_messages TO ct_return.

  ENDMETHOD.

  METHOD validate_mandatory_fields.
    "*---------------------------------------------------------------------*
    "* Validate that all mandatory fields are populated
    "*---------------------------------------------------------------------*

    " Invoice number
    IF is_invoice-invoice_id IS INITIAL.
      APPEND VALUE #(
        type    = 'E'
        id      = 'ZEINV'
        number  = '001'
        message = 'Invoice number is mandatory'
        message_v1 = ''
      ) TO et_messages.
    ENDIF.

    " Invoice date
    IF is_invoice-invoice_date IS INITIAL.
      APPEND VALUE #(
        type    = 'E'
        id      = 'ZEINV'
        number  = '002'
        message = 'Invoice date is mandatory'
      ) TO et_messages.
    ENDIF.

    " Customer ID
    IF is_invoice-customer_id IS INITIAL.
      APPEND VALUE #(
        type    = 'E'
        id      = 'ZEINV'
        number  = '003'
        message = 'Customer ID is mandatory'
      ) TO et_messages.
    ENDIF.

    " Currency
    IF is_invoice-currency IS INITIAL.
      APPEND VALUE #(
        type    = 'E'
        id      = 'ZEINV'
        number  = '004'
        message = 'Currency is mandatory'
      ) TO et_messages.
    ENDIF.

    " Company code
    IF is_invoice-company_code IS INITIAL.
      APPEND VALUE #(
        type    = 'E'
        id      = 'ZEINV'
        number  = '005'
        message = 'Company code is mandatory'
      ) TO et_messages.
    ENDIF.

    " Seller information
    IF is_invoice-seller_name IS INITIAL.
      APPEND VALUE #(
        type    = 'W'
        id      = 'ZEINV'
        number  = '006'
        message = 'Seller name is missing'
      ) TO et_messages.
    ENDIF.

    IF is_invoice-seller_address IS INITIAL.
      APPEND VALUE #(
        type    = 'W'
        id      = 'ZEINV'
        number  = '007'
        message = 'Seller address is missing'
      ) TO et_messages.
    ENDIF.

  ENDMETHOD.

  METHOD validate_tax_calculation.
    "*---------------------------------------------------------------------*
    "* Validate tax calculation accuracy
    "*---------------------------------------------------------------------*

    DATA: lv_calculated_tax   TYPE wrbtr,
          lv_line_total       TYPE wrbtr,
          lv_expected_total   TYPE wrbtr,
          lv_tax_rate         TYPE kbetr,
          lv_difference       TYPE wrbtr,
          lv_tolerance        TYPE wrbtr VALUE '0.01'.

    " Calculate total from line items
    LOOP AT is_invoice-items INTO DATA(ls_item).
      lv_line_total = lv_line_total + ls_item-line_amount.
    ENDLOOP.

    " Get tax rate from configuration
    SELECT SINGLE kbetr
      FROM konp
      INTO lv_tax_rate
      WHERE kschl = is_invoice-tax_code
        AND datab <= sy-datum
        AND datbi >= sy-datum.

    IF sy-subrc = 0.
      " Calculate expected tax
      lv_calculated_tax = lv_line_total * ( lv_tax_rate / 1000 ).

      " Compare with invoice tax amount (with tolerance for rounding)
      lv_difference = abs( lv_calculated_tax - is_invoice-tax_amount ).

      IF lv_difference > lv_tolerance.
        APPEND VALUE #(
          type       = 'E'
          id         = 'ZEINV'
          number     = '010'
          message    = 'Tax calculation error'
          message_v1 = |Expected: { lv_calculated_tax }|
          message_v2 = |Got: { is_invoice-tax_amount }|
          message_v3 = |Difference: { lv_difference }|
        ) TO et_messages.
      ENDIF.
    ELSE.
      " Tax code not found
      APPEND VALUE #(
        type    = 'W'
        id      = 'ZEINV'
        number  = '011'
        message = |Tax code { is_invoice-tax_code } not found or not valid|
      ) TO et_messages.
    ENDIF.

    " Validate total amount = line total + tax
    lv_expected_total = lv_line_total + is_invoice-tax_amount.
    lv_difference = abs( lv_expected_total - is_invoice-total_amount ).

    IF lv_difference > lv_tolerance.
      APPEND VALUE #(
        type       = 'E'
        id         = 'ZEINV'
        number     = '012'
        message    = 'Total amount mismatch'
        message_v1 = |Expected: { lv_expected_total }|
        message_v2 = |Got: { is_invoice-total_amount }|
      ) TO et_messages.
    ENDIF.

  ENDMETHOD.

  METHOD validate_customer_credit_limit.
    "*---------------------------------------------------------------------*
    "* Check if invoice would exceed customer credit limit
    "*---------------------------------------------------------------------*

    DATA: lv_credit_limit     TYPE klimk,
          lv_current_balance  TYPE wrbtr,
          lv_available_credit TYPE wrbtr,
          lv_credit_exposure  TYPE wrbtr.

    " Get customer credit limit
    SELECT SINGLE klimk
      FROM knkk
      INTO lv_credit_limit
      WHERE kunnr = is_invoice-customer_id
        AND kkber = '0001'. " Credit control area

    IF sy-subrc = 0 AND lv_credit_limit > 0.
      " Get current customer balance (open items)
      SELECT SUM( dmbtr )
        FROM bsid
        INTO lv_current_balance
        WHERE kunnr = is_invoice-customer_id
          AND bukrs = is_invoice-company_code
          AND augbl = ''. " Open items only

      IF sy-subrc = 0.
        lv_credit_exposure = lv_current_balance + is_invoice-total_amount.
        lv_available_credit = lv_credit_limit - lv_current_balance.

        " Check if invoice would exceed credit limit
        IF lv_credit_exposure > lv_credit_limit.
          APPEND VALUE #(
            type       = 'W'
            id         = 'ZEINV'
            number     = '020'
            message    = 'Customer credit limit would be exceeded'
            message_v1 = |Limit: { lv_credit_limit CURRENCY = is_invoice-currency }|
            message_v2 = |Current: { lv_current_balance CURRENCY = is_invoice-currency }|
            message_v3 = |Invoice: { is_invoice-total_amount CURRENCY = is_invoice-currency }|
            message_v4 = |Available: { lv_available_credit CURRENCY = is_invoice-currency }|
          ) TO et_messages.
        ENDIF.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD validate_us_tax_requirements.
    "*---------------------------------------------------------------------*
    "* Validate US-specific tax requirements
    "* Different states have different requirements
    "*---------------------------------------------------------------------*

    DATA: lv_state TYPE regio,
          lv_tax_jurisdiction TYPE string.

    " Get customer state from address
    SELECT SINGLE regio
      FROM kna1
      INTO lv_state
      WHERE kunnr = is_invoice-customer_id.

    IF sy-subrc = 0.
      " State-specific validations
      CASE lv_state.

        WHEN 'CA'. " California
          " California requires specific tax jurisdiction codes
          IF is_invoice-tax_jurisdiction IS INITIAL.
            APPEND VALUE #(
              type    = 'E'
              id      = 'ZEINV'
              number  = '030'
              message = 'California requires tax jurisdiction code'
            ) TO et_messages.
          ENDIF.

          " California sales tax validation
          IF is_invoice-tax_amount > 0.
            " Validate tax rate is within CA range (7.25% - 10.25%)
            DATA(lv_tax_percentage) = ( is_invoice-tax_amount / is_invoice-net_amount ) * 100.
            IF lv_tax_percentage < 7 OR lv_tax_percentage > 11.
              APPEND VALUE #(
                type       = 'W'
                id         = 'ZEINV'
                number     = '031'
                message    = 'California tax rate seems incorrect'
                message_v1 = |Tax %: { lv_tax_percentage }|
              ) TO et_messages.
            ENDIF.
          ENDIF.

        WHEN 'NY'. " New York
          " New York requires sales tax ID on invoice
          IF is_invoice-seller_tax_id IS INITIAL.
            APPEND VALUE #(
              type    = 'E'
              id      = 'ZEINV'
              number  = '032'
              message = 'New York requires seller tax ID on invoice'
            ) TO et_messages.
          ENDIF.

        WHEN 'TX'. " Texas
          " Texas has specific requirements for certain industries
          " Example validation
          IF is_invoice-industry_code = 'OIL' OR is_invoice-industry_code = 'GAS'.
            " Additional validation for oil & gas industry
            IF is_invoice-tax_exemption_cert IS INITIAL AND is_invoice-tax_amount = 0.
              APPEND VALUE #(
                type    = 'W'
                id      = 'ZEINV'
                number  = '033'
                message = 'Texas O&G: Zero tax requires exemption certificate'
              ) TO et_messages.
            ENDIF.
          ENDIF.

        WHEN 'FL'. " Florida
          " Florida doesn't have state income tax but has sales tax
          " Validate sales tax for applicable items

        WHEN 'DE' OR 'MT' OR 'NH' OR 'OR'. " No sales tax states
          " These states have no sales tax
          IF is_invoice-tax_amount > 0.
            APPEND VALUE #(
              type       = 'W'
              id         = 'ZEINV'
              number     = '034'
              message    = 'This state typically has no sales tax'
              message_v1 = |State: { lv_state }|
            ) TO et_messages.
          ENDIF.

      ENDCASE.
    ENDIF.

    " Validate tax exemption certificate if tax is zero
    IF is_invoice-tax_amount = 0 AND is_invoice-tax_exempt_cert IS INITIAL.
      APPEND VALUE #(
        type    = 'W'
        id      = 'ZEINV'
        number  = '035'
        message = 'Zero tax amount but no exemption certificate provided'
      ) TO et_messages.
    ENDIF.

    " Validate seller tax ID format (EIN: XX-XXXXXXX)
    IF is_invoice-seller_tax_id IS NOT INITIAL.
      IF NOT is_invoice-seller_tax_id CP '##-#######'.
        APPEND VALUE #(
          type       = 'W'
          id         = 'ZEINV'
          number     = '036'
          message    = 'Seller EIN format may be incorrect'
          message_v1 = |Expected: XX-XXXXXXX|
          message_v2 = |Got: { is_invoice-seller_tax_id }|
        ) TO et_messages.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD validate_line_items.
    "*---------------------------------------------------------------------*
    "* Validate invoice line items
    "*---------------------------------------------------------------------*

    DATA: lv_line_number TYPE i,
          lv_line_total  TYPE wrbtr.

    " Check that invoice has at least one line item
    IF lines( is_invoice-items ) = 0.
      APPEND VALUE #(
        type    = 'E'
        id      = 'ZEINV'
        number  = '040'
        message = 'Invoice must have at least one line item'
      ) TO et_messages.
      RETURN.
    ENDIF.

    " Validate each line item
    LOOP AT is_invoice-items INTO DATA(ls_item).
      lv_line_number = sy-tabix.

      " Quantity must be positive
      IF ls_item-quantity <= 0.
        APPEND VALUE #(
          type       = 'E'
          id         = 'ZEINV'
          number     = '041'
          message    = 'Line item quantity must be positive'
          message_v1 = |Line: { lv_line_number }|
        ) TO et_messages.
      ENDIF.

      " Unit price validation
      IF ls_item-unit_price < 0.
        APPEND VALUE #(
          type       = 'E'
          id         = 'ZEINV'
          number     = '042'
          message    = 'Unit price cannot be negative'
          message_v1 = |Line: { lv_line_number }|
        ) TO et_messages.
      ENDIF.

      " Line amount validation (quantity × unit price)
      DATA(lv_expected_line_amount) = ls_item-quantity * ls_item-unit_price.
      IF abs( lv_expected_line_amount - ls_item-line_amount ) > '0.01'.
        APPEND VALUE #(
          type       = 'E'
          id         = 'ZEINV'
          number     = '043'
          message    = 'Line amount calculation error'
          message_v1 = |Line: { lv_line_number }|
          message_v2 = |Expected: { lv_expected_line_amount }|
          message_v3 = |Got: { ls_item-line_amount }|
        ) TO et_messages.
      ENDIF.

      " Item description
      IF ls_item-item_description IS INITIAL.
        APPEND VALUE #(
          type       = 'W'
          id         = 'ZEINV'
          number     = '044'
          message    = 'Item description is missing'
          message_v1 = |Line: { lv_line_number }|
        ) TO et_messages.
      ENDIF.

      " Unit of measure
      IF ls_item-unit_of_measure IS INITIAL.
        APPEND VALUE #(
          type       = 'E'
          id         = 'ZEINV'
          number     = '045'
          message    = 'Unit of measure is mandatory'
          message_v1 = |Line: { lv_line_number }|
        ) TO et_messages.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD validate_payment_terms.
    "*---------------------------------------------------------------------*
    "* Validate payment terms and due date
    "*---------------------------------------------------------------------*

    " Due date must be after invoice date
    IF is_invoice-due_date IS NOT INITIAL.
      IF is_invoice-due_date < is_invoice-invoice_date.
        APPEND VALUE #(
          type    = 'E'
          id      = 'ZEINV'
          number  = '050'
          message = 'Due date cannot be before invoice date'
        ) TO et_messages.
      ENDIF.

      " Warn if due date is more than 120 days out
      DATA(lv_days_diff) = is_invoice-due_date - is_invoice-invoice_date.
      IF lv_days_diff > 120.
        APPEND VALUE #(
          type       = 'W'
          id         = 'ZEINV'
          number     = '051'
          message    = 'Due date is more than 120 days from invoice date'
          message_v1 = |Days: { lv_days_diff }|
        ) TO et_messages.
      ENDIF.
    ENDIF.

    " Validate payment method code if provided
    IF is_invoice-payment_means_code IS NOT INITIAL.
      " UN/ECE 4461 payment means codes
      CASE is_invoice-payment_means_code.
        WHEN '1' OR '2' OR '3' OR '10' OR '20' OR '30' OR '31' OR '42' OR '48' OR '49' OR '57' OR '58' OR '59'.
          " Valid codes - no error
        WHEN OTHERS.
          APPEND VALUE #(
            type       = 'W'
            id         = 'ZEINV'
            number     = '052'
            message    = 'Payment means code may be invalid'
            message_v1 = |Code: { is_invoice-payment_means_code }|
          ) TO et_messages.
      ENDCASE.
    ENDIF.

  ENDMETHOD.

  METHOD validate_format_compliance.
    "*---------------------------------------------------------------------*
    "* Validate format-specific compliance rules
    "*---------------------------------------------------------------------*

    CASE iv_format_type.
      WHEN 'UBL' OR 'UBL_DBNA_2_3' OR 'UBL_PEPPOL_3_0'.
        " UBL-specific validations

        " Invoice type code (380 = Commercial invoice)
        IF is_invoice-invoice_type_code IS INITIAL.
          APPEND VALUE #(
            type    = 'E'
            id      = 'ZEINV'
            number  = '060'
            message = 'Invoice type code is mandatory for UBL'
          ) TO et_messages.
        ENDIF.

        " Document currency code (ISO 4217)
        IF NOT is_invoice-currency CP '[A-Z][A-Z][A-Z]'.
          APPEND VALUE #(
            type       = 'E'
            id         = 'ZEINV'
            number     = '061'
            message    = 'Currency code must be ISO 4217 format'
            message_v1 = |Got: { is_invoice-currency }|
          ) TO et_messages.
        ENDIF.

      WHEN 'CXML_ARIBA'.
        " cXML-specific validations
        " Add Ariba-specific validation rules

      WHEN 'EDI_810'.
        " EDI-specific validations
        " Add EDI-specific validation rules

    ENDCASE.

  ENDMETHOD.

ENDCLASS.
