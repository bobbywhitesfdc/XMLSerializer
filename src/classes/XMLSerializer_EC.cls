/**
 * Demo the XML Serializer using a VF page
 **/ 
public with sharing class XMLSerializer_EC {
    private final ApexPages.StandardController controller;
    private final Id id;
    public Account acct { get; private set;}
    public String xml{get; private set;}
    public String xsd {get; private set;}

    public XMLSerializer_EC(ApexPages.StandardController controller) {
        this.controller=controller;
        this.id = this.controller.getRecord()==null ? null : this.controller.getRecord().id;
        
        if (this.id == null) {
            this.xml = 'Not initialized';
            this.xsd = 'Not initialized';
        } else {
           XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(id.getSOBjectType(),'Export','Contacts,Cases');
                
           List<Account> results = (List<Account>) util.executeQuery(id);
        
           XMLSerializer serializer = new XMLSerializer();
           this.xml = serializer.serialize(results);
            
           this.xsd = util.generateXSD();
        }
    }
}