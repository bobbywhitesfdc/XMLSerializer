/**
 * Generates dynamic SOQL to fetch a record and its child relationships in a single query.
 *
 * Companion to JSONSerializer.  Reuses the same FieldSet-driven and child-relation
 * query generation logic from XMLSerializerQueryUtil, with XSD generation removed.
 *
 * @author Bobby White
 * @date   2026-04-26
 **/
public with sharing class JSONSerializerQueryUtil {

    public static final String DEFAULT_FIELDSET_NAME = 'Export';

    private final Schema.DescribeSObjectResult describe;
    private final String fieldSetName;
    private final String[] childRelationNames;

    /**
     * @param parentType          Schema.SObjectType of the object being queried
     * @param fieldSetName        Name of the FieldSet to use; falls back to 'Export',
     *                            then to all fields if no FieldSet is found
     * @param childRelationsParam Comma-separated child relationship API names (e.g. "Contacts,Cases")
     **/
    public JSONSerializerQueryUtil(Schema.SObjectType parentType,
                                   String fieldSetName,
                                   String childRelationsParam) {
        if (parentType == null) {
            throw new JSONSerializerQueryUtilException(
                'JSONSerializerQueryUtil: parentType must not be null');
        }

        this.describe           = parentType.getDescribe();
        this.fieldSetName       = String.isEmpty(fieldSetName) ? DEFAULT_FIELDSET_NAME : fieldSetName;
        this.childRelationNames = String.isEmpty(childRelationsParam)
            ? new String[0]
            : childRelationsParam.split(',');
    }

    /**
     * Executes the generated SOQL and returns matching records.
     *
     * @param idOfParent  Id of the parent record to fetch
     **/
    public List<SObject> executeQuery(Id idOfParent) {
        String query = 'SELECT ' + generateSelectList(describe);

        for (String relName : childRelationNames) {
            query += ', ' + generateChildSubQuery(describe, relName.trim());
        }

        query += ' FROM ' + describe.getName() + ' WHERE Id = :idOfParent';

        Logger.debug('JSONSerializerQueryUtil.executeQuery: ' + query);

        return Database.query(query);
    }

    /** Returns the comma-separated SELECT list for a given SObject describe. **/
    public String generateSelectList(Schema.DescribeSObjectResult d) {
        List<String> fields = getFieldList(d);
        return String.join(fields, ', ');
    }

    private String generateChildSubQuery(Schema.DescribeSObjectResult parentDescribe,
                                         String relName) {
        Schema.ChildRelationship cr = getChildRelByName(parentDescribe, relName);
        return '( SELECT ' + generateSelectList(cr.getChildSObject().getDescribe())
             + ' FROM ' + cr.getRelationshipName() + ' )';
    }

    private List<String> getFieldList(Schema.DescribeSObjectResult d) {
        if (d == null) throw new JSONSerializerQueryUtilException('Schema.Describe must not be null');

        Schema.FieldSet fs = d.fieldSets.getMap().get(this.fieldSetName);

        List<String> fList = new List<String>();

        if (fs == null) {
            Logger.debug('JSONSerializerQueryUtil: ' + d.getName() + ' has no FieldSet "' + this.fieldSetName + '", using all fields');
            for (String name : d.fields.getMap().keySet()) {
                fList.add(d.fields.getMap().get(name).getDescribe().getLocalName());
            }
        } else {
            Logger.debug('JSONSerializerQueryUtil: ' + d.getName() + ' using FieldSet "' + fs.getName() + '"');
            for (FieldSetMember m : fs.getFields()) {
                fList.add(m.getFieldPath());
            }
        }

        return fList;
    }

    private Schema.ChildRelationship getChildRelByName(Schema.DescribeSObjectResult d,
                                                        String relName) {
        for (Schema.ChildRelationship cr : d.getChildRelationships()) {
            if (cr.getRelationshipName() == relName) return cr;
        }
        throw new JSONSerializerQueryUtilException(
            'Invalid child relationship name: ' + relName + ' on ' + d.getName());
    }

    public class JSONSerializerQueryUtilException extends Exception {}
}
