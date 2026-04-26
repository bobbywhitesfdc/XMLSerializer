/**
 * Helper that is focused on interpretation of Datatype
 * and mapping to XMLSchema type
 * 
 **/ 
public class XMLSerializerDataTypeHelper {
    public static final String DTM_FORMAT = 'yyyy-MM-dd\'T\'HH:mm:ssZ';
    public static final String XSD_STRING = 'xs:string';
    public static final String XSD_DATETIME = 'xs:dateTime';
    public static final String XSD_DATE = 'xs:date';
    public static final String XSD_BOOLEAN = 'xs:boolean';
    public static final String XSD_DECIMAL = 'xs:decimal';
    public static final String XSD_LONG = 'xs:long';
    public static final String XSD_URI = 'xs:anyURI';
    
    private final Schema.DescribeSObjectResult describe;
    private final String currentFieldName;
    private final Schema.DescribeFieldResult fieldDescribe;
    
    public XMLSerializerDataTypeHelper(Schema.DescribeSObjectResult describe, String currentFieldName) {
        assert(describe!=null,'Describe is required!');
        assert(currentFieldName!=null,'CurrentFieldName is required!');

        this.describe = describe;
        this.currentFieldName = currentFieldName;
        this.fieldDescribe = getFieldDescribe(currentFieldName);
    }
    
    public String getXMLType() {
        Schema.DisplayType fType = fieldDescribe.getType();
        
        String xmlType = XSD_STRING;
        
        if (fType == Schema.DisplayType.DATETIME) {
           xmlType = XSD_DATETIME; 
        } else if (fType == Schema.DisplayType.DATE) {
           xmlType = XSD_DATE; 
        } else if (fType == Schema.DisplayType.BOOLEAN) {
            xmlType = XSD_BOOLEAN;
        } else if (fType == Schema.DisplayType.CURRENCY) {
            xmlType = XSD_DECIMAL;
        } else if (fType == Schema.DisplayType.INTEGER) {
            xmlType = XSD_LONG;
        } else if (fType == Schema.DisplayType.EMAIL) {
            xmlType = XSD_URI;
        }  else if (fType == Schema.DisplayType.URL) {
            xmlType = XSD_URI;
        }

        return xmlType;
    }

    public String getMinCardinality() {
        return fieldDescribe.isNillable() ? '0' : '1';
    }
    
    public boolean isEnumeration() {
        Schema.DisplayType fType = fieldDescribe.getType();
        return fType == Schema.DisplayType.MULTIPICKLIST || fType == Schema.DisplayType.PICKLIST;
    }
    
    public boolean isMultiSelectPickList() {
        return fieldDescribe.getType() == Schema.DisplayType.MULTIPICKLIST;
    }
    
    /**
     * Compose a synthetic list name to hold Multi-Valued-Picklist
     **/ 
    public String getSyntheticListName() {
        return currentFieldName + '_mvpl';
    }

    /**
     * Because we're using special handling for MultiValue Picklists, all fields are max cardinality '1'
     **/ 
    public String getMaxCardinality() {
        return '1';
    }
    
    public List<String> getEnumerationValues() {
        List<String> pickListValues = new List<String>();
        for(Schema.PicklistEntry plentry : fieldDescribe.getPicklistValues()) {
            pickListValues.add(plentry.getValue());
        }
        
        return pickListValues;
    }
    
    /**
     * Format the Field Value to an XML Schema compliant type format
     * 
     * Special handling is required for Datetime and Date formats
     **/ 
    public String formatValue(Object theFieldValue) {
        assert(theFieldValue!=null,'field (' + currentFieldName + ') value must not be null!');
        System.debug(currentFieldName + '=' + getXMLType());
        
        if (getXMLType()==XSD_DATETIME) {
           Datetime dt = (Datetime) theFieldValue;
           String fullValue = dt.format(DTM_FORMAT);
           return fullValue.left(19); // trim off the precision past Seconds
            
        } else if (getXMLType()==XSD_DATE) {
           Date theDate = (Date) theFieldValue;
           Datetime dt = Datetime.newInstance(theDate, Time.newInstance(0, 0, 0, 0));
           String fullValue = dt.format('yyyy-MM-ddZ');
           return fullValue.left(10); // trim off the precision past Days

        } else {
            // Default handling is just to cast to String
            return ''+theFieldValue;
        }
    }
  
    private Schema.DescribeFieldResult getFieldDescribe(String currentFieldName) {
        Schema.SObjectField sObjField = describe.fields.getMap().get(currentFieldName);
        assert(sObjField!=null,'Invalid fieldname: ' + currentFieldName);
        return  describe.fields.getMap().get(currentFieldName).getDescribe();
    }
    
    private void assert(boolean condition, String message) {
        if (!condition) throw new XMLSDHelperException(message);
    }
    
    public class XMLSDHelperException extends Exception {}
}