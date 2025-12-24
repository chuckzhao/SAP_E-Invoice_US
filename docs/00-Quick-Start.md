# Quick Start Guide - SAP E-Invoicing for US

## Prerequisites

- SAP S/4HANA 1809+ or SAP ECC 6.0 EHP7+
- SAP BTP account with DRC entitlements
- Company identifiers (EIN, DUNS, or GLN)
- Trading partner network registration (DBNAlliance, Peppol, or Ariba)

## 5-Step Quick Setup

### Step 1: System Preparation (30 minutes)

```abap
" Check SAP Note 3568654 is applied
" Verify SAP_EDOC and SAP_AIF components are active
" Assign user authorizations: S_EDOC_ALL, S_AIF_CUST
```

### Step 2: Activate Company Codes (15 minutes)

**Table:** EDOCOMPANYACTIV

1. Maintain company codes for e-invoicing
2. Select document types (SD invoices, FI invoices)
3. Set activation date

### Step 3: Configure BTEs (20 minutes)

**Transaction:** FIBF

1. Event 00001120 → Assign FM: EDOC_CREATE_FROM_ACCOUNTING_DOC
2. Event 00001430 → Assign FM: EDOC_CREATE_FROM_BILLING_DOC
3. Activate events

### Step 4: Setup AIF Interface (45 minutes)

**Transaction:** /AIF/CUST

```
1. Create Namespace: Z_EINVOICE_US
2. Define Interface: OUTBOUND_INVOICE_DBN
3. Create Structure Mapping (SAP → UBL 2.3)
4. Define Value Mappings (UoM, Tax codes)
5. Configure validation rules
```

### Step 5: Cloud Integration (60 minutes)

**SAP Cloud Connector:**
1. Install Cloud Connector on-premise server
2. Connect to BTP subaccount
3. Add ABAP system mapping

**SAP BTP:**
1. Create destination to on-premise system
2. Create CPI integration flow
3. Configure DBNAlliance endpoint

## Test Your Setup

1. Create test invoice in SAP
2. Check eDocument created in EDOC_COCKPIT
3. Verify transmission in CPI monitoring
4. Confirm receipt at trading partner

## Next Steps

- Review [Complete Implementation Guide](01-Complete-Implementation-Guide.md)
- Explore [Code Examples](05-Custom-Development.md)
- Configure [Error Handling](05-Custom-Development.md#monitoring-and-error-handling)

## Common Issues

| Issue | Solution |
|-------|----------|
| eDocument not created | Check BTE activation in FIBF |
| AIF interface error | Verify structure mapping configuration |
| Cloud Connector fails | Check firewall rules for outbound traffic |
| Transmission error | Validate trading partner endpoint configuration |

---

**Estimated Total Setup Time:** 2-3 hours for basic configuration
