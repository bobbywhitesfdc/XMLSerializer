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

<Root>
  <Account>
    <Name>MyAccount</Name>
    <Description>This is the description</Description>
    <Contacts>
        <Contact>
           <Name>Albert Einstein</Name>
           <Email>emc2@manhattanproject.gov</Email>
        </Contact>
        <Contact>
           <Name>Robert Oppenheimer</Name>
           <Email>bob@manhattanproject.gov</Email>
        </Contact>
    </Contacts>
  </Account>
</Root>
