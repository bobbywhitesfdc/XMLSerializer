/**
 * Invocable wrapper for JSONSerializer.
 *
 * Exposes the serializer to Flow and Prompt Builder via @InvocableMethod.
 *
 * Each invocation accepts a single JSONSerializerRequest and returns a
 * JSONSerializerResult containing the serialized JSON string.
 *
 * Example Flow wiring:
 *   Input:  recordId       = {!$Record.Id}
 *           objectApiName  = "Account"
 *           childRelations = "Contacts,Cases"
 *           fieldSetName   = "Export"          (leave blank for all fields)
 *           includeId      = false
 *           includeFieldMap= true
 *   Output: jsonOutput     → pass to a Prompt template input variable
 *
 * @author Bobby White
 * @date   2026-04-26
 **/
public with sharing class JSONSerializerInvocable {

    // ─── Input ────────────────────────────────────────────────────────────────

    public class JSONSerializerRequest {

        @InvocableVariable(label='Record Id'
                           description='Id of the record to serialize'
                           required=true)
        public Id recordId;

        @InvocableVariable(label='Object API Name'
                           description='API name of the SObject (e.g. Account)'
                           required=true)
        public String objectApiName;

        @InvocableVariable(label='Child Relationship Names'
                           description='Comma-separated child relationship API names (e.g. Contacts,Cases). Leave blank for none.'
                           required=false)
        public String childRelations;

        @InvocableVariable(label='Field Set Name'
                           description='API name of the FieldSet to use. Defaults to "Export". Leave blank to include all fields.'
                           required=false)
        public String fieldSetName;

        @InvocableVariable(label='Include Record Id'
                           description='When true, the Salesforce Id is included as "_id" on each serialized object.'
                           required=false)
        public Boolean includeId;

        @InvocableVariable(label='Include Field Map'
                           description='When true, a "_fieldMap" entry is added to each object mapping Label to API name.'
                           required=false)
        public Boolean includeFieldMap;
    }

    // ─── Output ───────────────────────────────────────────────────────────────

    public class JSONSerializerResult {

        @InvocableVariable(label='JSON Output'
                           description='Serialized JSON string suitable for use as a Prompt grounding input.')
        public String jsonOutput;

        @InvocableVariable(label='Success'
                           description='True if serialization succeeded.')
        public Boolean success;

        @InvocableVariable(label='Error Message'
                           description='Populated when success is false.')
        public String errorMessage;
    }

    // ─── Entry point ──────────────────────────────────────────────────────────

    @InvocableMethod(
        label='Serialize Record to JSON'
        description='Serializes a Salesforce record and its child relationships to a sparse JSON string optimized for LLM prompt grounding.'
        category='Prompt'
    )
    public static List<JSONSerializerResult> serialize(List<JSONSerializerRequest> requests) {
        List<JSONSerializerResult> results = new List<JSONSerializerResult>();

        for (JSONSerializerRequest req : requests) {
            JSONSerializerResult res = new JSONSerializerResult();
            try {
                res.jsonOutput = serializeOne(req);
                res.success    = true;
            } catch (Exception ex) {
                Logger.error('JSONSerializerInvocable: serialization failed', ex);
                res.success      = false;
                res.errorMessage = ex.getMessage();
            } finally {
                Logger.saveLog();
            }
            results.add(res);
        }

        return results;
    }

    // ─── Internal ─────────────────────────────────────────────────────────────

    private static String serializeOne(JSONSerializerRequest req) {
        Schema.SObjectType sObjType = Schema.getGlobalDescribe().get(req.objectApiName);
        if (sObjType == null) {
            throw new JSONSerializerInvocableException(
                'Unknown object API name: ' + req.objectApiName);
        }

        JSONSerializerQueryUtil util = new JSONSerializerQueryUtil(
            sObjType,
            req.fieldSetName,
            req.childRelations
        );

        List<SObject> records = util.executeQuery(req.recordId);

        JSONSerializer.JSONSerializerOptions opts = new JSONSerializer.JSONSerializerOptions();
        opts.includeId       = req.includeId       == true;
        opts.includeFieldMap = req.includeFieldMap == true;

        return new JSONSerializer(opts).serialize(records);
    }

    public class JSONSerializerInvocableException extends Exception {}
}
