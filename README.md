# XMLSerializer
Apex utility to serialize a collection of Objects to XML

A) It's sparse in it's approach and only serializes the data that's been fetched
B) Latest revision is Strongly Typed
C) Optional Query Generator uses FieldSets + Child Relation names to generate query and fetch data
D) Includes XML Schema Generation

Usage1: Manual Query

        Account testAccount = [SELECT Id, Name, Description, (SELECT Name, Email From Contacts)
                                 From Account 
                                Where Id = :parentAcct.id];
        
        // Serialize the object to XML and check for the object and it's populated fields
        XMLSerializer serializer = new XMLSerializer();
        String output = serializer.serialize(testAccount);


Usage2: Generated Query

           XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(id.getSOBjectType(),'Export','Contacts,Cases');
                
           List<Account> results = (List<Account>) util.executeQuery(id);
        
           XMLSerializer serializer = new XMLSerializer();
           this.xml = serializer.serialize(results);
            
Usage3: Generate XML Schema

           XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(id.getSOBjectType(),'Export','Contacts,Cases');

           this.xsd = util.generateXSD();
