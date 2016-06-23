/**
 * Demo the XML Serializer using a VF page
 **/ 
public with sharing class XMLSerializer_EC {
    public static final String NOT_INITIALIZED = 'Not initialized';
    public Account acct { get; private set;}
    public String xml{get; private set;}
    public String xsd {get; private set;}

    public XMLSerializer_EC(ApexPages.StandardController controller) {
        Id id = controller.getRecord()==null ? null : controller.getRecord().id;
        
        if (id == null) {
            this.xml = NOT_INITIALIZED;
            this.xsd = NOT_INITIALIZED;
        } else {
           XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(id.getSOBjectType(),'Export','Contacts,Cases');
                
           List<Account> results = (List<Account>) util.executeQuery(id);
        
           XMLSerializer serializer = new XMLSerializer();
           this.xml = serializer.serialize(results);
            
           this.xsd = util.generateXSD();
        }
    }
}