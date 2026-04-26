/**
 * Serializes Salesforce SObject records to a sparse JSON representation optimized for
 * grounding LLM summarization prompts.
 *
 * Design principles:
 *  - Sparse: only populated fields are included (via getPopulatedFieldsAsMap)
 *  - Label keys: field labels ("Annual Revenue") are used as JSON keys rather than
 *    API names ("AnnualRevenue"), making the output immediately readable by a language model
 *  - Native types: numbers and booleans are emitted as JSON primitives, not strings
 *  - Optional _id: record Ids are omitted by default; enable via JSONSerializerOptions
 *  - Optional field map: a "_fieldMap" entry can be added per object listing Label→APIName
 *    pairs for every field present in the record; useful when the consumer needs to
 *    round-trip back to Salesforce
 *
 * Output shape (single Account with Contacts child relation):
 * {
 *   "records": [
 *     {
 *       "_type": "Account",
 *       "_id": "001...",          // only when options.includeId == true
 *       "Account Name": "Acme",
 *       "Annual Revenue": 5000000,
 *       "Contacts": [
 *         { "_type": "Contact", "Full Name": "Jane Smith", "Email": "jane@acme.com" }
 *       ],
 *       "_fieldMap": {            // only when options.includeFieldMap == true
 *         "Account Name": "Name",
 *         "Annual Revenue": "AnnualRevenue"
 *       }
 *     }
 *   ]
 * }
 *
 * @author Bobby White
 * @date   2026-04-26
 **/
public class JSONSerializer {

    /** Configuration options passed to the serializer. **/
    public class JSONSerializerOptions {
        /** When true, the Salesforce record Id is included as "_id" on each object. **/
        public Boolean includeId    { get; set; }
        /**
         * When true, a "_fieldMap" entry is added to each object containing a map of
         * Label → APIName for every field that was serialized.
         **/
        public Boolean includeFieldMap { get; set; }

        public JSONSerializerOptions() {
            this.includeId       = false;
            this.includeFieldMap = false;
        }
    }

    private final JSONSerializerOptions options;

    public JSONSerializer() {
        this.options = new JSONSerializerOptions();
    }

    public JSONSerializer(JSONSerializerOptions opts) {
        this.options = opts != null ? opts : new JSONSerializerOptions();
    }

    // ─── Public entry points ─────────────────────────────────────────────────

    /** Serializes a single top-level record. **/
    public String serialize(SObject theObject) {
        return serialize(new List<SObject>{ theObject });
    }

    /** Serializes a list of top-level records. **/
    public String serialize(List<SObject> theObjects) {
        List<Object> records = new List<Object>();
        for (SObject current : theObjects) {
            records.add(serializeToMap(current));
        }
        String result = JSON.serializePretty(new Map<String, Object>{ 'records' => records });
        Logger.saveLog();
        return result;
    }

    // ─── Internal ─────────────────────────────────────────────────────────────

    private Map<String, Object> serializeToMap(SObject theObject) {
        Schema.DescribeSObjectResult describe = theObject.getSObjectType().getDescribe();
        Map<String, Object> node = new Map<String, Object>();

        node.put('_type', describe.getName());

        if (options.includeId && theObject.Id != null) {
            node.put('_id', theObject.Id);
        }

        Map<String, Object> fieldsToValue = theObject.getPopulatedFieldsAsMap();

        // Field map is built only when the option is on; we collect entries as we go
        Map<String, String> fieldMap = options.includeFieldMap
            ? new Map<String, String>()
            : null;

        for (String fieldName : fieldsToValue.keySet()) {
            // Compound fields (e.g. BillingAddress) appear in getPopulatedFieldsAsMap
            // with a null value when no sub-fields are set; skip them.
            if (fieldsToValue.get(fieldName) == null) continue;

            Boolean isChildRel = isChildRelation(theObject, fieldName);

            if (isChildRel) {
                List<SObject> children = theObject.getSObjects(fieldName);
                List<Object> childNodes = new List<Object>();
                for (SObject child : children) {
                    childNodes.add(serializeToMap(child));
                }
                // Use the relationship name directly as the key (e.g. "Contacts")
                node.put(fieldName, childNodes);

            } else {
                JSONSerializerDataTypeHelper helper =
                    new JSONSerializerDataTypeHelper(describe, fieldName);

                String label = helper.getFieldLabel();

                if (helper.isMultiSelectPickList()) {
                    String raw = '' + fieldsToValue.get(fieldName);
                    node.put(label, helper.splitMultiPicklist(raw));
                } else {
                    node.put(label, helper.formatValue(fieldsToValue.get(fieldName)));
                }

                if (fieldMap != null) {
                    fieldMap.put(label, fieldName);
                }
            }
        }

        if (fieldMap != null && !fieldMap.isEmpty()) {
            node.put('_fieldMap', fieldMap);
        }

        Logger.debug('JSONSerializer.serializeToMap: ' + describe.getName()
            + ' fields=' + fieldsToValue.keySet().size());

        return node;
    }

    private static Boolean isChildRelation(SObject theObject, String fieldName) {
        for (Schema.ChildRelationship cr : theObject.getSObjectType()
                                                    .getDescribe()
                                                    .getChildRelationships()) {
            if (cr.getRelationshipName() == fieldName) return true;
        }
        return false;
    }
}
