/**
 * XMLSerializerQueryUtil is a utility class that generates dynamic SOQL to fetch an object
 * and it's child relations in a single query.
 * 
 * It's intended to be used as a companion to XMLSerializer to retrieve the data.
 * 
 * This utility makes use of the Schema classes to interrogate the data model and compose the query.
 * 
 * By default, it will retrieve all of the fields but no child relations for a given object
 * 
 * SELECT * FROM Account --> SELECT Id, name, .... From  Account Where Id = :hostVar
 * 
 * Uses a FieldSet (if supplied) to limit which fields are included
 * 
 * 
 * @Author Bobby White
 * @company Salesforce.com
 * @email bobby.white@salesforce.com
 * @date  June 16, 2016 
 **/ 
public with sharing class XMLSerializerQueryUtil {
    public static final String DEFAULT_FIELDSET_NAME = 'Export';
    public static final String XMLSCHEMA_NS = 'http://www.w3.org/2001/XMLSchema';
    public static final String XMLSCHEMA_PREFIX = 'xs';
    public static final String XMLSCHEMA_ELEMENT = 'schema';
    public static final String XSD_ELEMENT = 'xs:element';
    public static final String XSD_COMPLEXTYPE = 'xs:complexType';
    public static final String XSD_SIMPLETYPE = 'xs:simpleType';
    public static final String XSD_RESTRICTION = 'xs:restriction';
    public static final String XSD_ENUMERATION = 'xs:enumeration';
    public static final String XSD_SEQUENCE = 'xs:sequence';
    public static final String XSD_ALL = 'xs:all';
    public static final String XSD_ATTRIBUTE = 'xs:attribute';
    public static final String XSD_NAME_ATTR = 'name';
    public static final String XSD_MIN_ATTR = 'minOccurs';
    public static final String XSD_MAX_ATTR = 'maxOccurs';
    
    public static final String NOT_INITIALIZED = 'XMLSerializerQueryUtil Not initialized properly - parameters missing';
    
    // For performance and convenience, hold onto these values
    private final Schema.DescribeSObjectResult describe;
    private final String fieldSetName;
    private final String[] childRelationsNames;
    /**
     *  Constructor taking the type of the object to use
     * 
     * @param parentType   Schema.SObjectType for the Object type that is parent on the query
     **/ 
    public XMLSerializerQueryUtil(Schema.SObjectType parentType, String fieldSetName, String childRelationsParam) {
        if (parentType == null) throw new XMLSerializerQueryUtilException(NOT_INITIALIZED);
         
        this.describe = parentType.getDescribe();
        
        this.fieldSetName = String.isEmpty(fieldSetName) ? DEFAULT_FIELDSET_NAME : fieldSetName;
        this.childRelationsNames = String.isEmpty(childRelationsParam) ? (new String[0]) : childRelationsParam.split(',');
    }
    
    /**
     * Generate the XSD that defines what is allowed/required in the XML
     * 
     * All of the inputs are resolved by the constructor
     * 
     * Root
     *   Parent Type
     *      1:n fields in Parent
     *   
     **/ 
    public String generateXSD() {
        
        Dom.Document xsd = new Dom.Document();
        Dom.XmlNode schemaRoot = xsd.createRootElement(XMLSCHEMA_ELEMENT, XMLSCHEMA_NS, XMLSCHEMA_PREFIX);
        schemaRoot.setAttribute('attributeFormDefault','unqualified');
        schemaRoot.setAttribute('elementFormDefault','qualified');

        // Root
        Dom.XmlNode rootType = schemaRoot.addChildElement(XSD_ELEMENT, null, null);
        rootType.setAttribute(XSD_NAME_ATTR,'Root');
        
        Dom.XmlNode parentTypeOuter = rootType.addChildElement(XSD_COMPLEXTYPE, null, null);
        Dom.XmlNode parentTypeSequence = parentTypeOuter.addChildElement(XSD_SEQUENCE, null, null);
        
        Dom.XmlNode parentAllNode = createXSDTypeElementWithFields(parentTypeSequence,describe);

        // 0 to N ChildRelations
        for (String childRelName : this.childRelationsNames) {
            Schema.ChildRelationship cr = getChildRelByName(describe,childRelName);
            
            Dom.XmlNode childRelElement = parentAllNode.addChildElement(XSD_ELEMENT, null, null);
            childRelElement.setAttribute(XSD_NAME_ATTR,childRelName);
            childRelElement.setAttribute(XSD_MAX_ATTR, '1');
            childRelElement.setAttribute(XSD_MIN_ATTR,'0');


            Dom.XmlNode crOuter = childRelElement.addChildElement(XSD_COMPLEXTYPE, null, null);
            Dom.XmlNode crInner = crOuter.addChildElement(XSD_SEQUENCE, null, null);

            createXSDTypeElementWithFields(crInner,cr.getChildSObject().getDescribe());
        }

        return xsd.toXmlString();
    }
    
    /**
     * Handle elements related to a specific Object (excluding child relations)
     * Any field in this object should be optional  (min=0,max=1)
     **/ 
    private Dom.XmlNode createXSDTypeElementWithFields(Dom.XmlNode current, Schema.DescribeSObjectResult d) {
        
        // Parent Object 
        Dom.XmlNode parentElement = current.addChildElement(XSD_ELEMENT, null, null);
        parentElement.setAttribute(XSD_NAME_ATTR,d.getName());
        parentElement.setAttribute(XSD_MAX_ATTR, 'unbounded');
        parentElement.setAttribute(XSD_MIN_ATTR,'0');

        Dom.XmlNode parentTypeInner = parentElement.addChildElement(XSD_COMPLEXTYPE, null, null);
        Dom.XmlNode parentTypeInnerSequence = parentTypeInner.addChildElement(XSD_ALL, null, null);

        // Fields on Parent Object
        for (String currentFieldName : getFieldList(d)) {
            XMLSerializerDataTypeHelper dthelper = new XMLSerializerDataTypeHelper(d,currentFieldName);

            Dom.XmlNode currentField = parentTypeInnerSequence.addChildElement(XSD_ELEMENT, null, null);
            currentField.setAttribute(XSD_NAME_ATTR, currentFieldName);
            currentField.setAttribute(XSD_MIN_ATTR, dtHelper.getMinCardinality());
            currentField.setAttribute(XSD_MAX_ATTR, dtHelper.getMaxCardinality());

            if (dthelper.isMultiSelectPickList()) {
                // Multivalued picklist requires synthetic list to hold the multiple values
                Dom.XmlNode synthenticListNode = currentField;
                // OVERRIDE the top level field name;
                synthenticListNode.setAttribute(XSD_NAME_ATTR, dtHelper.getSyntheticListName());
                // Create a complextype & sequence nested under the list
                Dom.XmlNode complexTypeNode = synthenticListNode.addChildElement(XSD_COMPLEXTYPE,null,null);
                Dom.XmlNode sequenceNode = complexTypeNode.addChildElement(XSD_SEQUENCE,null,null);
                // Recreate the currentField node, nesting it underneath
                currentField = sequenceNode.addChildElement(XSD_ELEMENT, null, null); 
                currentField.setAttribute(XSD_NAME_ATTR, currentFieldName);
                currentField.setAttribute(XSD_MIN_ATTR, dtHelper.getMinCardinality());
                // Override the cardinality
                currentField.setAttribute(XSD_MAX_ATTR, 'unbounded');
            }
            
            if (dtHelper.isEnumeration()) {
                // Declare the simple type
                DOM.XmlNode simpleType = currentField.addChildElement(XSD_SIMPLETYPE,null,null);
                // Restriction
                DOM.XmlNode restrictionNode = simpleType.addChildElement(XSD_RESTRICTION,null,null);
                restrictionNode.setAttribute('base',dtHelper.getXMLType());
                // Add enumeration values
                for (String picklistValue : dtHelper.getEnumerationValues()) {
                    DOM.XmlNode enumNode = restrictionNode.addChildElement(XSD_ENUMERATION,null,null);
                    enumNode.setAttribute('value',picklistValue);
                }
            } else {
                // Handle type with a simple 1:1 mapping to a Standard XML Schema type
                currentField.setAttribute('type', dtHelper.getXMLType());     
            }
            
            //TODO - handle MULTIVALUED ("unbounded") by nesting values

        }
        
        Dom.XmlNode attrNode = parentTypeInner.addChildElement(XSD_ATTRIBUTE, null, null);
        attrNode.setAttribute('type', 'xs:string');
        attrNode.setAttribute(XSD_NAME_ATTR, 'id');
        attrNode.setAttribute('use', 'optional');
        
        return parentTypeInnerSequence;
    }
    
    /**
     * Generate the query
     * 
     * @param ifOfParent - id of parent record
     **/ 
    public List<SObject> executeQuery(Id idOfParent) {
        String query = 'SELECT ';
        
        // Append the fields
        query += generateSelectList(describe);
        
        for (String childRelName : childRelationsNames) {
            query += ', ' + generateChildRelSubQuery(describe,childRelName);
        }
        
        // Append FROM and WHERE clauses
        query += ' FROM ' + describe.getName();
        query += ' WHERE id = :idOfParent';
        
        System.debug(query);
        
        return Database.query(query);
    }
    
    private String generateChildRelSubQuery(Schema.DescribeSObjectResult parentDescribe, String childRelName) {
        Schema.ChildRelationship cr = getChildRelByName(parentDescribe,childRelName);
        
        String query = '( SELECT ';
        
        query += generateSelectList(cr.getChildSObject().getDescribe());
        
        query += ' FROM ' + cr.getRelationshipName() + ' ) ';
        return query;
    }
    
    private Schema.ChildRelationship getChildRelByName(Schema.DescribeSObjectResult parentDescribe, String childRelName) {
       for (Schema.ChildRelationship current : parentDescribe.getChildRelationships()) {
            if (current.getRelationshipName()==childRelName) {
                return current;
            }
        }
        throw new XMLSerializerQueryUtilException('Child Relationship name invalid!' + childRelName);
    }
    
    /**
     * Generate the Select List portion of the Query using all of the available 
     * fields in the parent
     **/ 
    public String generateSelectList(Schema.DescribeSObjectResult d) {
        String selectList = '';
        boolean firstField = true;
                
        for (String current : getFieldList(d)) {
            if (firstField) {
                firstField= false; // disable after first field processed
            } else {
                selectList += ', ';
            }
            selectList += current;
        }
        return selectList;
        
    }
    
    private List<String> getFieldList(Schema.DescribeSObjectResult d) {
        System.Assert(d!=null,'Schema.Describe must not be null!');
        
        List<String> fList = new List<String>();
        
        Schema.FieldSet fs= d.fieldSets.getMap().get(this.fieldSetName);
        
        if (fs==null) {
            // fallback to getting all fields
            System.debug('Object: ' + d.getName() + ' using * (all fields)');
            for (String  currentName : d.fields.getMap().keySet()) {
                Schema.DescribeFieldResult field = d.fields.getMap().get(currentName).getDescribe();
                fList.add(field.getLocalName());
            }
            
        } else {
            // use only the fields in the fieldset
            System.debug('Object: ' + d.getName() + ' using fieldSet: ' + fs.getName());
            for(FieldSetMember current : fs.getFields()) {
                fList.add(current.getFieldPath());
            }
        }
        
        return fList;

    }
    
    public class XMLSerializerQueryUtilException extends Exception {
        
    }
    

}