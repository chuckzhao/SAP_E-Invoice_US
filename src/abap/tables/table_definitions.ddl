*&---------------------------------------------------------------------*
*& Custom Table Definitions for SAP E-Invoicing US
*&---------------------------------------------------------------------*
*& These tables support the e-invoicing solution
*& Create these via SE11 or as CDS views
*&---------------------------------------------------------------------*

*----------------------------------------------------------------------*
* Table: ZCUST_EINV_FORMAT
* Purpose: Store customer e-invoice format preferences
*----------------------------------------------------------------------*
@EndUserText.label : 'Customer E-Invoice Format Preference'
@AbapCatalog.enhancementCategory : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zcust_einv_format {
  key kunnr        : kunnr;           // Customer Number
  format           : char20;          // Format (DBNA, PEPPOL, ARIBA, EDI, CUSTOM)
  network          : char30;          // Network Name
  endpoint_id      : char50;          // Customer's endpoint ID
  active           : char1;           // Active flag
  valid_from       : datum;           // Valid from date
  valid_to         : datum;           // Valid to date
  created_by       : syuname;         // Created by
  created_date     : sydatum;         // Created date
  changed_by       : syuname;         // Changed by
  changed_date     : sydatum;         // Changed date
}

*----------------------------------------------------------------------*
* Table: ZCOMP_IDENTIFIERS
* Purpose: Store company identifiers (EIN, DUNS, GLN)
*----------------------------------------------------------------------*
@EndUserText.label : 'Company Identifiers'
@AbapCatalog.enhancementCategory : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zcomp_identifiers {
  key bukrs        : bukrs;           // Company Code
  ein              : char12;          // Employer Identification Number
  duns             : char9;           // DUNS Number
  gln              : char13;          // Global Location Number
  business_name    : char80;          // Legal business name
  tax_id           : char20;          // State tax ID
  certific_key     : char50;          // Certificate alias for signing
  active           : char1;           // Active flag
  created_by       : syuname;
  created_date     : sydatum;
  changed_by       : syuname;
  changed_date     : sydatum;
}

*----------------------------------------------------------------------*
* Table: ZCUST_TP_ENDPOINT
* Purpose: Trading partner endpoint configurations
*----------------------------------------------------------------------*
@EndUserText.label : 'Trading Partner Endpoints'
@AbapCatalog.enhancementCategory : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zcust_tp_endpoint {
  key kunnr            : kunnr;       // Customer Number
  key interface_type   : char30;      // Interface type
  endpoint_url         : char255;     // Endpoint URL
  access_point_id      : char50;      // Access point provider ID
  authentication_type  : char20;      // AUTH type (CERT, OAUTH2, BASIC)
  certificate_alias    : char50;      // Certificate for AS4
  username             : char40;      // Username (if basic auth)
  test_mode            : char1;       // Test/Production flag
  active               : char1;
  created_by           : syuname;
  created_date         : sydatum;
  changed_by           : syuname;
  changed_date         : sydatum;
}

*----------------------------------------------------------------------*
* Table: ZEDOC_INTERFACE_LOG
* Purpose: Log interface type determination decisions
*----------------------------------------------------------------------*
@EndUserText.label : 'E-Document Interface Log'
@AbapCatalog.enhancementCategory : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zedoc_interface_log {
  key log_id          : sysuuid_x16;  // Log entry ID
  bukrs               : bukrs;        // Company code
  partner             : bu_partner;   // Business partner
  source_doc_type     : char10;       // Source document type
  source_doc_no       : char20;       // Source document number
  interface_type      : char30;       // Determined interface type
  format_type         : char20;       // Format (UBL, cXML, EDI)
  network             : char30;       // Network name
  created_by          : syuname;
  created_date        : sydatum;
  created_time        : syuzeit;
}

*----------------------------------------------------------------------*
* Table: ZEDOC_TRANS_LOG
* Purpose: Transmission log for e-documents
*----------------------------------------------------------------------*
@EndUserText.label : 'E-Document Transmission Log'
@AbapCatalog.enhancementCategory : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zedoc_trans_log {
  key trans_id        : sysuuid_x16;  // Transmission ID
  edoc_no             : char35;       // eDocument number
  trans_date          : sydatum;      // Transmission date
  trans_time          : syuzeit;      // Transmission time
  status              : char2;        // Status (01=Success, 02=Failed)
  http_status         : int4;         // HTTP status code
  response_message    : char255;      // Response message
  endpoint_url        : char255;      // Endpoint URL used
  retry_count         : int2;         // Retry attempts
  error_msg           : string;       // Full error message
  created_by          : syuname;
  created_date        : sydatum;
}

*----------------------------------------------------------------------*
* Table: ZEINV_TAX_JURISDICTION
* Purpose: US State tax jurisdiction codes
*----------------------------------------------------------------------*
@EndUserText.label : 'US Tax Jurisdiction Codes'
@AbapCatalog.enhancementCategory : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zeinv_tax_jurisdiction {
  key state           : char2;        // State code
  key jurisdiction    : char10;       // Jurisdiction code
  description         : char80;       // Description
  tax_rate_min        : dec(5,2);     // Minimum tax rate %
  tax_rate_max        : dec(5,2);     // Maximum tax rate %
  active              : char1;
  valid_from          : datum;
  valid_to            : datum;
}

*----------------------------------------------------------------------*
* Table: ZEINV_UOM_MAPPING
* Purpose: Unit of Measure mapping SAP <-> UBL/cXML
*----------------------------------------------------------------------*
@EndUserText.label : 'UoM Mapping for E-Invoicing'
@AbapCatalog.enhancementCategory : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zeinv_uom_mapping {
  key sap_uom         : msehi;        // SAP UoM
  key format_type     : char20;       // Format (UBL, CXML, EDI)
  external_code       : char10;       // External code
  description         : char40;       // Description
  active              : char1;
}

*----------------------------------------------------------------------*
* Table: ZEINV_INVOICE_ARCHIVE
* Purpose: Archive sent e-invoices for compliance (7 years)
*----------------------------------------------------------------------*
@EndUserText.label : 'E-Invoice Archive'
@AbapCatalog.enhancementCategory : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #NOT_ALLOWED
define table zeinv_invoice_archive {
  key archive_id      : sysuuid_x16;  // Archive ID
  edoc_no             : char35;       // eDocument number
  invoice_no          : char16;       // Invoice number
  customer_id         : kunnr;        // Customer
  invoice_date        : datum;        // Invoice date
  total_amount        : wrbtr_cs;     // Total amount
  currency            : waers;        // Currency
  xml_content         : rawstring;    // XML content (compressed)
  pdf_content         : rawstring;    // PDF (if applicable)
  transmission_status : char2;        // Transmission status
  sent_date           : sydatum;      // Date sent
  retention_until     : sydatum;      // Retention until date
  archived_by         : syuname;
  archived_date       : sydatum;
}

*----------------------------------------------------------------------*
* Sample Data for Configuration Tables
*----------------------------------------------------------------------*

* ZCUST_EINV_FORMAT - Sample entries
* KUNNR     | FORMAT  | NETWORK         | ENDPOINT_ID    | ACTIVE
* ----------|---------|-----------------|----------------|--------
* 0000100001| DBNA    | DBNAlliance     | EIN::12-3456789| X
* 0000100002| PEPPOL  | OpenPeppol      | GLN::1234567890| X
* 0000100003| ARIBA   | Ariba Network   | AN1234567890   | X
* 0000100004| EDI     | Traditional EDI | DUNS::987654321| X

* ZCOMP_IDENTIFIERS - Sample entry
* BUKRS | EIN          | DUNS      | GLN           | BUSINESS_NAME
* ------|--------------|-----------|---------------|------------------
* 1000  | 12-3456789   | 123456789 | 1234567890123 | ABC Manufacturing Inc.
* 2000  | 98-7654321   | 987654321 | 9876543210987 | XYZ Corporation

* ZEINV_UOM_MAPPING - Sample entries
* SAP_UOM | FORMAT_TYPE | EXTERNAL_CODE | DESCRIPTION
* --------|-------------|---------------|-------------
* EA      | UBL         | C62           | Each/Unit
* ST      | UBL         | H87           | Piece
* KG      | UBL         | KGM           | Kilogram
* LB      | UBL         | LBR           | Pound
* EA      | CXML        | EA            | Each
* BX      | CXML        | BX            | Box
* CS      | CXML        | CS            | Case
* EA      | EDI         | EA            | Each
* BX      | EDI         | BX            | Box

* ZEINV_TAX_JURISDICTION - Sample entries
* STATE | JURISDICTION | DESCRIPTION          | TAX_RATE_MIN | TAX_RATE_MAX
* ------|--------------|----------------------|--------------|-------------
* CA    | CA-001       | California State     | 7.25         | 10.25
* NY    | NY-001       | New York State       | 4.00         | 8.875
* TX    | TX-001       | Texas State          | 6.25         | 8.25
* FL    | FL-001       | Florida State        | 6.00         | 7.50
* IL    | IL-001       | Illinois State       | 6.25         | 10.25
