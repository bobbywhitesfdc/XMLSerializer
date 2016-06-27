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
    public static final Integer NUM_TEST_ACCOUNTS = 5;
    public static final String TEST_WEBSITE = 'www.acme.com';
    public static final Date TEST_DATE = Date.newInstance(2017,11,15);
    public static final String TEST_COLORS = 'Red;Green;Blue';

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
      
        Test.startTest();
        
        Account parentAcct = [SELECT Id 
                            From Account 
                           WHERE Id IN (SELECT AccountId From Contact) LIMIT 1];
                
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
        
        System.Assert(verifyDom(doc),'DOM verification failed');
        
        Test.stopTest();
        
    }
    
    
    testMethod static void testBasicDataTypes() {        
        Test.startTest();
        
        List<Account> testAccounts = [SELECT Id
                                      , Name
                                      , Description
                                      , (SELECT Name
                                                                          , Email
                                                                          , BirthDate
                                                                          , Phone
                                                                       From Contacts)
                                        From Account 
                                       LIMIT :NUM_TEST_ACCOUNTS];
        
        // Serialize the object to XML and check for the object and it's populated fields
        XMLSerializer serializer = new XMLSerializer();
        String output = serializer.serialize(testAccounts);
        System.debug(output);
        
        DOM.Document doc = new DOM.Document();
        doc.load(output);
        
        DOM.XmlNode root = doc.getRootElement();
        List<DOM.XmlNode> children = root.getChildElements();
        
        verifyDom(doc);
        
        System.Assert(children.size()==NUM_TEST_ACCOUNTS,'Expected ' + NUM_TEST_ACCOUNTS + ' Accounts!');
        for(DOM.XmlNode child : children) {
            System.Assert(child.getName() == 'Account','Expected to find Account, got ' + child.getName());
        }
        
        Test.stopTest();
    }
    
    testMethod static void testAdvancedDataTypes() {
                                                  
        Test.startTest();
        
        List<Account> testAccounts = [SELECT Id
                                      , Name
                                      , Description
                                      , Type
                                      , CurrencyIsoCode
                                      , LastModifiedDate
                                      , IsCustomerPortal
                                      , Website
                                      , RenewalDate__c
                                      , Favorite_Colors__c
                                      , LoyaltyPoints__c
                                      , (SELECT Name
                                                                          , Email
                                                                          , BirthDate
                                                                          , Phone
                                                                       From Contacts)
                                        From Account 
                                       LIMIT :NUM_TEST_ACCOUNTS];
        
        // Serialize the object to XML and check for the object and it's populated fields
        XMLSerializer serializer = new XMLSerializer();
        String output = serializer.serialize(testAccounts);
        System.debug(output);
        
        DOM.Document doc = new DOM.Document();
        doc.load(output);
        
        DOM.XmlNode root = doc.getRootElement();
        List<DOM.XmlNode> children = root.getChildElements();
        
        System.Assert(!children.isEmpty(),'Must contain top level Accounts');
        DOM.XmlNode acct1 = children[0];
        System.AssertEquals(acct1.getChildElement('Website', null).getText(),TEST_WEBSITE,'Website does not match');
        System.AssertEquals(Date.valueOf(acct1.getChildElement('RenewalDate__c', null).getText())
                           ,TEST_DATE,'Website does not match');
        
        // Multivalued Picklist - Verify that expected values are found
        DOM.XmlNode mvpl = acct1.getChildElement('Favorite_Colors__c_mvpl', null);
        
        Map<String,String> actual = new Map<String,String>();
        
        for (DOM.XmlNode item : mvpl.getChildElements()) {
            if (item.getName()=='Favorite_Colors__c') {
                actual.put(item.getText(),item.getText());
            }
        }

        for (String current : TEST_COLORS.split(';')) {
            System.Assert(actual.containsKey(current),'Expected value missing! ' + current);
        }

        

        

        
        
        verifyDom(doc);                                                  
    }
    
    testMethod static void testSingleton() {
                    
        Test.startTest();
        
        // Fetch the object and it's children using SOQL with a relationship query
        
        List<Account> testAccounts2 = [SELECT Id, Name, Description
                                       , (SELECT Name, Email From Contacts)
                                       , (SELECT Id, Subject, Description, Status, Type, ContactId From Cases)
                                 From Account LIMIT :NUM_TEST_ACCOUNTS ];
        
        
        // Serialize the object to XML and check for the object and it's populated fields
        XMLSerializer serializer = new XMLSerializer();
         
        // Only Serialize the first one to test this other overload of serialize();    
        String output = serializer.serialize(testAccounts2[0]);
        System.debug(output);
        
        // Use the Dom directly so we can validate the nodes we expect have been created
        DOM.Document doc = serializer.getDom();
        
        // Explicitly Verify the DOM hierarchy
        System.Assert(verifyDom(doc),'DOM failed verification');

        Test.stopTest();
        
    }
    
    testMethod static void testCollection() {

        
        Test.startTest();
        
        // Fetch the object and it's children using SOQL with a relationship query
        
        List<Account> testAccounts2 = [SELECT Id, Name, Description
                                       , (SELECT Name, Email From Contacts)
                                       , (SELECT Id, Subject, Description, Status, Type, ContactId From Cases)
                                 From Account LIMIT :NUM_TEST_ACCOUNTS ];
        
        
        // Serialize the object to XML and check for the object and it's populated fields
        XMLSerializer serializer = new XMLSerializer();
        String output = serializer.serialize(testAccounts2);
        System.debug(output);
        
        // Use the Dom directly so we can validate the nodes we expect have been created
        DOM.Document doc = serializer.getDom();
        
        // Explicitly Verify the DOM hierarchy
        System.Assert(verifyDom(doc),'DOM failed verification');

        Test.stopTest();
        
    }
    
    private static Account createTestAccount() {
        // Create a single account and populate a few properties
        return new Account(Name='Acme',Description='Acme Corporation',AnnualRevenue=5000000.00,Type='Customer',RenewalDate__c= Date.newInstance(2017, 11, 15));
    }
    
    private static List<Account> createTestAccounts(Integer n) {
        // Create a collection of Accounts and set a few properties
        List<Account> testAccounts = new List<Account>();
        for (Integer i=0; i < n; i++) {
            Account testAccount = new Account(Name='Test'+i
                                          ,Description='Test description #'+i
                                          ,AnnualRevenue=1.0
                                          ,Type='Customer'
                                          ,RenewalDate__c= Date.newInstance(2017, 11, 15)
                                          ,Favorite_Colors__c= TEST_COLORS
                                          ,LoyaltyPoints__c = 2315
                                          ,Website=TEST_WEBSITE);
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
                                            ,accountId = parent.id, birthdate = Date.valueOf('1994-09-10'));

        contacts.add(childContact2);
        Contact childContact3 = new Contact(FirstName='Andrew',LastName='McLean',email='andy.mac@acme.com'
                                            ,accountId = parent.id, birthdate = Date.valueOf('1994-09-10'));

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
        
    private static boolean verifyDom(DOM.Document doc) {
        final String typeName = 'Account';
        final String childRelName = 'Contacts';
        final String childTypeName = 'Contact';
                // Explicitly Verify the DOM hierarchy
        System.AssertEquals(doc.getRootElement().getName(),'Root','Expected to find Root named Root');
        System.Assert(doc.getRootElement().getChildElement(typeName,null)!=null,'Expected to Find Account element');
        System.Assert(doc.getRootElement().getChildElement(typeName,null)
                      .getChildElement('Name',null)!=null,'Expected to find Root.Account.Name');
        System.Assert(doc.getRootElement().getChildElement(typeName,null)
                      .getChildElement('Description',null)!=null,'Expected to find Root.Account.Description');

        System.Assert(doc.getRootElement().getChildElement(typeName,null)
                      .getChildElement(childRelName,null)!=null,'Expected to find Root.Account.Contacts');
        System.Assert(doc.getRootElement().getChildElement(typeName,null)
                      .getChildElement(childRelName,null)
                      .getChildElement(childTypeName,null)!=null,'Expected to find Root.Account.Contacts.Contact');
        System.Assert(doc.getRootElement().getChildElement(typeName,null)
                      .getChildElement(childRelName,null)
                      .getChildElement(childTypeName,null)
                      .getChildElement('Name',null) !=null,'Expected to find Root.Account.Contacts.Contact.Name');
        System.Assert(doc.getRootElement().getChildElement(typeName,null)
                      .getChildElement(childRelName,null)
                      .getChildElement(childTypeName,null)
                      .getChildElement('Email',null) !=null,'Expected to find Root.Account.Contacts.Contact.Email');
        return true;
    }
    
    @testSetup static void setupAccountsContactsCases() {
        // Create a collection of accounts and populate a few properties
        List<Account> testAccounts = createTestAccounts(NUM_TEST_ACCOUNTS);
        insert testAccounts;
        List<Contact> testContacts = createTestContacts(testAccounts[0]);
        List<Case> testCases = createTestCases(testAccounts);   
        
        System.assert(!testAccounts.isEmpty(),'Must have test accounts! None found');
        System.assert(!testContacts.isEmpty(),'Must have test Contacts! None found');
        System.assert(!testCases.isEmpty(),'Must have test Cases! None found');

    }

}