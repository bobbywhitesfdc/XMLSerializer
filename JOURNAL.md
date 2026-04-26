# Development Journal — JSONSerializer

## Context

This project originated in 2016 as a Salesforce Apex utility to serialize SObject records to XML for ETL consumption. The XML format was schema-validated (XSD generated alongside), and the ETL tool handled field mapping downstream.

The work on this branch adapts those concepts for a different consumer: a language model used for summarization. The ETL tool cared about schema fidelity; the LLM cares about readability and semantic density.

---

## Session — 2026-04-26

### Goal

Leverage the existing serializer architecture but target sparse JSON optimized for grounding a summarization prompt, then wrap it in an SFDX project and verify it in a scratch org.

---

### Design decisions

**Use field labels as JSON keys, not API names**

The single most impactful change for prompt grounding. `"Annual Revenue": 5000000` gives a language model immediate semantic context; `"AnnualRevenue": 5000000` requires it to infer the meaning. This is the structural inversion from the XML version, where API names were used as element names because the ETL tool needed them for field mapping.

The cost is that a consumer who needs to write back to Salesforce loses the direct API name. Mitigated by the `_fieldMap` option (see below).

**Emit native JSON primitives, not strings**

The XML serializer stringified everything — XML has no native numeric or boolean types. JSON does. `formatValue()` in `JSONSerializerDataTypeHelper` returns `Boolean`, `Decimal`, `Long`, or `Integer` so `JSON.serializePretty()` emits `true`, `5000000`, not `"true"`, `"5000000"`. This matters because an LLM reading `"Annual Revenue": 5000000` can reason numerically about it; the string form `"5000000"` loses that signal.

**`_id` is off by default**

Record Ids add noise to a prompt without contributing to summarization. They are useful when the consuming system needs to round-trip back to Salesforce (e.g., to update a record after processing). Made it an explicit opt-in via `JSONSerializerOptions.includeId`.

**`_fieldMap` option: Label → API Name per object**

Addresses the round-trip concern without polluting the default output. When `includeFieldMap = true`, each serialized object gets a `_fieldMap` entry listing every field that was emitted, mapping its label back to its API name. This lets a downstream system (another Apex class, a Flow, an external service) reconstruct the API names if needed. The field map is built in the same pass as serialization — no extra describe calls.

**Multi-select picklists as JSON arrays**

The XML version created a synthetic wrapper element (`Favorite_Colors__c_mvpl`) containing repeated child elements. That structure exists because XML has no array type. In JSON the natural representation is a string array, which is also more useful as prompt grounding: `["Red", "Green", "Blue"]` vs. the synthetic wrapper.

**`generateXSD()` dropped entirely**

The XSD was useful as a contract between the XML serializer and the ETL tool's mapper. For prompt grounding there is no equivalent consumer — the LLM does not validate against a schema. Generating it would add dead surface area with no benefit.

**`Logger.saveLog()` placement**

Called once at the exit of the public `serialize()` method (not inside the recursive loop), and in the `finally` block of the invocable. This gives one Nebula Logger flush per top-level operation regardless of how many records or child objects are traversed. Calling `saveLog()` inside the loop would generate a log transaction per field, which would be expensive and noisy.

**`JSONSerializerInvocable` category set to `'Prompt'`**

Salesforce Prompt Builder surfaces `@InvocableMethod` actions filtered by category. Using `'Prompt'` ensures this action appears in the Prompt Builder action picker without requiring the user to search broadly. This is the correct category for actions that feed data into a prompt template.

---

### Bugs found during scratch org deployment

**Compound address fields with null values**

`getPopulatedFieldsAsMap()` returns compound field keys (e.g. `BillingAddress`, `ShippingAddress`) with `null` values when none of the component sub-fields (street, city, etc.) are populated. Both serializers asserted non-null before calling the data type helper, causing `XMLSDHelperException` / `JSONSerializerDataTypeHelperException` at runtime.

Fix: skip any entry in `getPopulatedFieldsAsMap()` whose value is `null` before branching into child-relation or field handling. This is also the semantically correct behavior for a sparse serializer — a null compound field carries no information worth grounding.

This bug was latent in the original XML serializer and only surfaced because the scratch org query fetched all fields (no FieldSet present), which exposed compound address fields that a narrower query would have excluded.

**`CurrencyIsoCode` requires multi-currency org feature**

`XMLSerializer_Test.testAdvancedDataTypes` queried `CurrencyIsoCode` on Account. Multi-currency is not enabled in the scratch org definition. Removed from the SOQL in the `force-app` copy of the test.

**`IsCustomerPortal` is not writable**

`JSONSerializer_Test` setup inserted Accounts with `IsCustomerPortal = false`. This field is system-managed and not DML-writable in Enterprise edition scratch orgs. Removed from the insert statement. The field is still usable for describe-level type inspection (the `testHelperFormatsNativeTypes` test passes a literal `true` to `formatValue()` without DML — that is fine).

---

### Source tree migration

The original project used the Metadata API format (`src/classes/*.cls`, no meta files). SFDX source format requires `force-app/main/default/classes/*.cls` with a companion `*.cls-meta.xml` per file.

Once the `force-app` tree was established and verified clean in the scratch org, the `src/` tree was removed. Keeping both would create a maintenance split — two places to apply every change — with no benefit, since `src/` was never the deployment target after the migration.

The three custom Account fields (`RenewalDate__c`, `Favorite_Colors__c`, `LoyaltyPoints__c`) required by the tests were defined as field-level metadata under `force-app/main/default/objects/Account/fields/`. These did not exist in the original project because the original was deployed to a persistent org where those fields already existed; the scratch org starts clean.

---

### Scratch org

- **Alias:** `json-serializer-scratch`
- **Dev hub:** `DEVHUB2` (`bobby.white@sfdc.dx.org`)
- **Username:** `test-e2gxzojpzabq@example.com`
- **Expires:** 2026-05-03
- **Nebula Logger:** v4.17.4, package `04tg70000004jmXAAQ`, installed

---

### Test results

46 local tests, all passing.

| Class | Tests | Notes |
|---|---|---|
| `JSONSerializer_Test` | 16 | Covers helper types, all serializer options, QueryUtil, Invocable |
| `XMLSerializer_Test` | 6 | Original tests; `CurrencyIsoCode` removed |
| `XMLSerializer_FTest` | 1 | Compound field null fix unlocked this |
| `XMLSerializerDataTypeHelper_Test` | 13 | Unchanged from original |
| `XMLSerializerQueryUtil_Test` | 7 | Unchanged from original |
| Nebula Logger suite | ~100+ | Installed package tests run as part of `RunLocalTests` |
