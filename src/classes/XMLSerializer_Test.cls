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
    
    
    testMethod static void testDataTypes() {
        final Integer NUM_TEST_ACCOUNTS = 5;
        List<Account> testData = createTestAccounts(NUM_TEST_ACCOUNTS);
        insert testData;
        
        List<Contact> contacts = createTestContacts(testData[0]);
        
        Test.startTest();
        
        List<Account> testAccounts = [SELECT Id, Name, Description, (SELECT Name
                                                                          , Email
                                                                          , BirthDate
                                                                          , Phone
                                                                          , Bio__C 
                                                                       From Contacts)
                                 From Account LIMIT :NUM_TEST_ACCOUNTS];
        
        // Serialize the object to XML and check for the object and it's populated fields
        XMLSerializer serializer = new XMLSerializer();
        String output = serializer.serialize(testAccounts);
        System.debug(output);
        Test.stopTest();
    }
    
    testMethod static void testCollection() {
        // Create a collection of accounts and populate a few properties
        final Integer NUM_TEST_ACCOUNTS = 5;
        List<Account> testAccounts = createTestAccounts(NUM_TEST_ACCOUNTS);
        insert testAccounts;
        List<Contact> testContacts = createTestContacts(testAccounts[0]);
        List<Case> testCases = createTestCases(testAccounts);        
        
        Test.startTest();
        
        // Fetch the object and it's children using SOQL with a relationship query
        
        List<Account> testAccounts2 = [SELECT Id, Name, Description
                                       , (SELECT Name, Email, Bio__c From Contacts)
                                       , (SELECT Id, Subject, Description, Status, Type, ContactId From Cases)
                                 From Account LIMIT :NUM_TEST_ACCOUNTS ];
        
        System.assert(!testAccounts2.isEmpty(),'Must have test accounts! None found');
        System.assert(!testCases.isEmpty(),'Must have test Cases! None found');
        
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

    
    
    
    public static List<Contact> createTestContacts(Account parent) {
        List<Contact> contacts = new List<Contact>();
        
        Contact childContact1 = new Contact(FirstName='Will',LastName='Goode',email='will.i.am@acme.com'
                                            ,accountId = parent.id, birthdate = Date.valueOf('1993-02-02')
                                            ,phone='(704)617-3515');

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
    
    /**
     * Create Test Cases linked to a parent account and contacts.
    **/
    public static List<Case> createTestCases(List<Account> parents) {
        List<Case> testCases = new List<Case>();
        
        // Build a unique list of ids to make the query efficient
        Set<Id> parentIds = new Set<Id>();
        for (Account current : parents) {
            parentIds.add(current.id);
        }
        
        System.Assert(!parentIds.isEmpty(),'No parent Accounts');
        
        for (Contact current : [SELECT id, accountId FROM Contact WHERE accountId = :parentIds]) {            
            Case case1 = new Case(  ContactId=current.id
                                  , AccountId=current.accountId
                                  , Description='Test Case Description'
                                  , Subject = 'Test Case Subject'
                                  , Status = 'New'
                                  , Type = 'Question');
            testCases.add(case1);
        }
        
        System.Assert(!testCases.isEmpty(),'No contacts found for Accounts');
        
        insert testCases;
        return testCases;
    }

}