# XMLSerializer
Apex utility to serialize a collection of Objects to XML

Usage:

        Account testAccount = [SELECT Id, Name, Description, (SELECT Name, Email From Contacts)
                                 From Account 
                                Where Id = :parentAcct.id];
        
        // Serialize the object to XML and check for the object and it's populated fields
        XMLSerializer serializer = new XMLSerializer();
        String output = serializer.serialize(testAccount);

It's sparse in it's approach and only serializes the data that's been fetched

Latest Revision is strongly typed
Enumerations are explicitly declared
XML Schema Generator is included
