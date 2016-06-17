/**
 * Unit Test class for XMLSerializer
 * 
 * @author Bobby White
 * @email Bobby.White@Salesforce.com
 * @date June 16, 2016
 * 
 **/ 
@isTest
public class XMLSerializer_Test {
    /**
     * Test serializing a standard object that stands alone
     * 
     * Ensure that we get valid XML and that the elements and attributes we expect to be set are found
     **/ 
    testmethod static void testStandardObjectSolo() {
        
        Account myAccount = createTestAccount();
        
        Test.startTest();
        
        // Serialize the object to XML and check for the object and it's populated fields
        String output = new XMLSerializer().serialize(myAccount);
        System.debug(output);
        
        System.Assert(output.contains('<Account'),'Expected to find Account Element');
        System.Assert(output.contains('<Name'),'Expected to find Name');
        Test.stopTest();

        
    }
    testMethod static void testStandardObjectNested() {
        // Create a single account and populate a few properties
        Account parentAcct = createTestAccount();
        insert parentAcct;
        
        // Create the nested Contacts
        List<Contact> childContacts = createTestContacts(parentAcct);
        
        
        Test.startTest();
        
        // Fetch the object and it's children using SOQL with a relationship query
        
        Account testAccount = [SELECT Id, Name, Description, (SELECT Name, Email From Contacts)
                                 From Account 
                                Where Id = :parentAcct.id];
        
        // Serialize the object to XML and check for the object and it's populated fields
        XMLSerializer serializer = new XMLSerializer();
        String output = serializer.serialize(testAccount);
        System.debug(output);
        
        // Use the Dom directly so we can validate the nodes we expect have been created
        DOM.Document doc = serializer.getDom();
        
        // Explicitly Verify the DOM hierarchy
        System.AssertEquals(doc.getRootElement().getName(),'Root','Expected to find Root named Root');
        System.Assert(doc.getRootElement().getChildElement('Account',null)!=null,'Expected to Find Account element');
        System.Assert(doc.getRootElement().getChildElement('Account',null)
                      .getChildElement('Name',null)!=null,'Expected to find Root.Account.Name');
        System.Assert(doc.getRootElement().getChildElement('Account',null)
                      .getChildElement('Description',null)!=null,'Expected to find Root.Account.Description');

        System.Assert(doc.getRootElement().getChildElement('Account',null)
                      .getChildElement('Contacts',null)!=null,'Expected to find Root.Account.Contacts');
        System.Assert(doc.getRootElement().getChildElement('Account',null)
                      .getChildElement('Contacts',null)
                      .getChildElement('Contact',null)!=null,'Expected to find Root.Account.Contacts.Contact');
        System.Assert(doc.getRootElement().getChildElement('Account',null)
                      .getChildElement('Contacts',null)
                      .getChildElement('Contact',null)
                      .getChildElement('Name',null) !=null,'Expected to find Root.Account.Contacts.Contact.Name');
        System.Assert(doc.getRootElement().getChildElement('Account',null)
                      .getChildElement('Contacts',null)
                      .getChildElement('Contact',null)
                      .getChildElement('Email',null) !=null,'Expected to find Root.Account.Contacts.Contact.Email');
        Test.stopTest();
        
    }
    
    testMethod static void testCollection() {
        // Create a collection of accounts and populate a few properties
        List<Account> testAccounts = createTestAccounts(20);
        insert testAccounts;
                
        
        Test.startTest();
        
        // Fetch the object and it's children using SOQL with a relationship query
        
        List<Account> testAccounts2 = [SELECT Id, Name, Description, (SELECT Name, Email From Contacts)
                                 From Account LIMIT 100];
        
        System.assert(!testAccounts2.isEmpty(),'Must have test accounts! None found');
        
        // Serialize the object to XML and check for the object and it's populated fields
        XMLSerializer serializer = new XMLSerializer();
        String output = serializer.serialize(testAccounts2);
        System.debug(output);
        
        // Use the Dom directly so we can validate the nodes we expect have been created
        DOM.Document doc = serializer.getDom();
        
        // Explicitly Verify the DOM hierarchy
        System.AssertEquals(doc.getRootElement().getName(),'Root','Expected to find Root named Root');
        System.Assert(doc.getRootElement().getChildElement('Account',null)!=null,'Expected to Find Account element');
        System.Assert(doc.getRootElement().getChildElement('Account',null)
                      .getChildElement('Name',null)!=null,'Expected to find Root.Account.Name');
        System.Assert(doc.getRootElement().getChildElement('Account',null)
                      .getChildElement('Description',null)!=null,'Expected to find Root.Account.Description');

        Test.stopTest();
        
    }
    
    private static Account createTestAccount() {
        // Create a single account and populate a few properties
        Account testAccount = new Account(Name='Acme',Description='Acme Corporation',AnnualRevenue=5000000.00,Type='Customer');
        return testAccount;
    }
    
    private static List<Account> createTestAccounts(Integer n) {
        // Create a collection of Accounts and set a few properties
        List<Account> testAccounts = new List<Account>();
        for (Integer i=0; i < n; i++) {
            Account testAccount = new Account(Name='Test'+i
                                          ,Description='Test description #'+i
                                          ,AnnualRevenue=1.0
                                          ,Type='Customer');
            testAccounts.add(testAccount); 
        }
        return testAccounts;
    }

    
    
    
    private static List<Contact> createTestContacts(Account parent) {
        List<Contact> contacts = new List<Contact>();
        
        Contact childContact1 = new Contact(FirstName='Will',LastName='Goode',email='will.i.am@acme.com'
                                            ,accountId = parent.id);
        contacts.add(childContact1);
        Contact childContact2 = new Contact(FirstName='David',LastName='Ross',email='david.ross@acme.com'
                                            ,accountId = parent.id);
        contacts.add(childContact2);
        Contact childContact3 = new Contact(FirstName='Andrew',LastName='McLean',email='andy.mac@acme.com'
                                            ,accountId = parent.id);
        contacts.add(childContact3);
        
        insert contacts;
        
        return contacts;
    }

}