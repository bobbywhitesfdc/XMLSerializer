/**
 * XMLSerializer is a utility class that creates a generic XML representation
 *  of a Salesforce record.
 * 
 * @Author Bobby White
 * @email bobby.white@salesforce.com
 * @date  June 16, 2016 
 **/ 
public class XMLSerializer {
    private final DOM.Document doc;
    public XMLSerializer() {
       doc = new DOM.Document();  
    }
    
    public DOM.Document getDom() {
        return doc;
    }
    
    /**
     * Normal entrypoint for Serializing a single instance of a top level object
     **/ 
    public  String serialize(SObject theObject) {
        dom.XmlNode root = doc.createRootElement('Root',null,null);
        serialize(theObject,root);
        return  doc.toXmlString();
    }
    
    public  String serialize(List<SObject> theObjects) {
        dom.XmlNode root = doc.createRootElement('Root',null,null);
        for (SOBject current : theObjects) {
            serialize(current,root);
        }
        return  doc.toXmlString();
    }
 
    
    /**
     * Internal entrypoint used to serialize a nested child object
     **/ 
    public dom.XmlNode serialize(SObject theObject, dom.XmlNode parent) {        

        // Create an element for the object  <Account id='{someId}'>

        dom.XmlNode current = parent.addChildElement(getTypeName(theObject),null,null);
        if (theObject.id != null) {
            current.setAttribute('id',theObject.id);        
        }
        
        
        
        // This call is critical, because it establishes the breadth of what we'll serialize
        // only POPULATED fields are returned
        Map<String, Object> fieldsToValue = theObject.getPopulatedFieldsAsMap();
        


        for (String fieldName : fieldsToValue.keySet()){
            dom.XmlNode fieldElement = current.addChildElement(fieldName,null,null);
            if (isChildRelation(theObject,fieldName)) {
                // Special Handling for a relation
                //fieldElement.addCommentNode('Child Objects go here');
                List<SObject> children = theObject.getSObjects(fieldName);
                for (SObject currentChild : children) {
                    serialize(currentChild,fieldElement);
                }
            } else {
                // Normal field add the value
               String fieldValue = ''+fieldsToValue.get(fieldName);
               fieldElement.addTextNode(fieldValue);
            }
        }

        
        return current;
    }
    
    private static String getTypeName(SObject theObject) {
        return theObject.getSObjectType().getDescribe().getName();
    }
        
    /**
     * Return true if this field is child relation
     **/ 
    private static boolean isChildRelation(SObject theObject, String fieldName) {
        
       boolean retVal = false;
       Schema.DescribeSObjectResult r = theObject.getSObjectType().getDescribe();
       for(Schema.ChildRelationship current : r.getChildRelationships()) {
           if (current.getRelationshipName() == fieldName) {
               retVal = true;
               break; // stop iterating
           }
       }

       //System.debug('isChildRelation '+fieldName + '='+ retVal);

       return retVal; 
    }

}