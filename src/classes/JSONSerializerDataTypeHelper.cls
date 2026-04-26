/**
 * Interprets Salesforce field metadata and formats values for JSON serialization.
 *
 * Key differences from XMLSerializerDataTypeHelper:
 *  - formatValue() returns native Apex types (Boolean, Decimal, Integer) instead of Strings
 *    so that JSON.serializePretty() emits proper JSON primitives
 *  - getFieldLabel() surfaces the human-readable label for use as the JSON key
 *  - Multi-select picklists are split into List<String> here rather than at the serializer layer
 *  - No XSD/schema-generation concerns
 *
 * @author Bobby White
 * @date   2026-04-26
 **/
public class JSONSerializerDataTypeHelper {

    public static final String DTM_FORMAT = 'yyyy-MM-dd\'T\'HH:mm:ss';
    public static final String DATE_FORMAT = 'yyyy-MM-dd';

    private final Schema.DescribeSObjectResult describe;
    private final String currentFieldName;
    private final Schema.DescribeFieldResult fieldDescribe;

    public JSONSerializerDataTypeHelper(Schema.DescribeSObjectResult describe, String currentFieldName) {
        guardNotNull(describe, 'Describe is required!');
        guardNotNull(currentFieldName, 'CurrentFieldName is required!');

        this.describe        = describe;
        this.currentFieldName = currentFieldName;
        this.fieldDescribe   = describe.fields.getMap().get(currentFieldName).getDescribe();
    }

    /** Returns the user-facing label for the field (e.g. "Annual Revenue" not "AnnualRevenue"). **/
    public String getFieldLabel() {
        return fieldDescribe.getLabel();
    }

    public Boolean isMultiSelectPickList() {
        return fieldDescribe.getType() == Schema.DisplayType.MULTIPICKLIST;
    }

    /**
     * Splits a raw multi-select picklist value (semicolon-delimited) into a List<String>.
     * Each value is trimmed to remove any extra whitespace.
     **/
    public List<String> splitMultiPicklist(String rawValue) {
        List<String> result = new List<String>();
        for (String v : rawValue.split(';')) {
            String trimmed = v.trim();
            if (!String.isEmpty(trimmed)) {
                result.add(trimmed);
            }
        }
        return result;
    }

    /**
     * Returns a native Apex value suitable for direct insertion into a Map<String,Object>
     * that will be serialized with JSON.serializePretty().
     *
     * Numbers  → Decimal / Integer (JSON number)
     * Booleans → Boolean           (JSON boolean)
     * Dates    → String ISO-8601   (JSON string — Salesforce Date is not a JSON primitive)
     * Others   → String
     **/
    public Object formatValue(Object theFieldValue) {
        guardNotNull(theFieldValue, 'Field (' + currentFieldName + ') value must not be null');

        Schema.DisplayType fType = fieldDescribe.getType();

        if (fType == Schema.DisplayType.DATETIME) {
            return ((Datetime) theFieldValue).format(DTM_FORMAT);

        } else if (fType == Schema.DisplayType.DATE) {
            Date d  = (Date) theFieldValue;
            Datetime dt = Datetime.newInstance(d, Time.newInstance(0, 0, 0, 0));
            return dt.format(DATE_FORMAT);

        } else if (fType == Schema.DisplayType.BOOLEAN) {
            return (Boolean) theFieldValue;

        } else if (fType == Schema.DisplayType.CURRENCY
                || fType == Schema.DisplayType.DOUBLE
                || fType == Schema.DisplayType.PERCENT) {
            return (Decimal) theFieldValue;

        } else if (fType == Schema.DisplayType.INTEGER) {
            return Integer.valueOf('' + theFieldValue);

        } else if (fType == Schema.DisplayType.LONG) {
            return Long.valueOf('' + theFieldValue);

        } else {
            return '' + theFieldValue;
        }
    }

    private void guardNotNull(Object val, String message) {
        if (val == null) throw new JSONSerializerDataTypeHelperException(message);
    }

    public class JSONSerializerDataTypeHelperException extends Exception {}
}
