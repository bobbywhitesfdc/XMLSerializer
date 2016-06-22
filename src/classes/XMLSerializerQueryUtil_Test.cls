/**
 * Unit test for the XMLSerializerQueryUtil
 * 
 * @author Bobby White
 * @company Salesforce.com
 * @email bobby.white@salesforce.com
 * @date June 20, 2016
 **/

@isTest
public class XMLSerializerQueryUtil_Test {
    testMethod static void testConstructorNoChild() {
        Account foo = new Account();
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(foo.getSOBjectType(),'','');
        System.Assert(true,'Initialized successfully');
    }
    testMethod static void testConstructorWithChildren() {
        Account foo = new Account();
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(foo.getSOBjectType(),'','Contacts,Cases');
        System.Assert(true,'Initialized successfully');
    }

    testMethod static void testConstructorWithBadChildren() {
        Account testAccount = new Account(Name='Test');
        insert testAccount;
        try {
            XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(testAccount.getSOBjectType(),'','Contacts,Cases,FooBar');
            util.executeQuery(testAccount.id);
            System.Assert(false,'Should never reach this line');
        } catch (XMLSerializerQueryUtil.XMLSerializerQueryUtilException ex) {
           System.Assert(true,'Expected Exception thrown');
        }
    }

    
    testMethod static void testConstructorNegative1() {
        try {
           XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(null,null,null);
            System.Assert(false,'test failed, should not have reached this line');
        } catch (XMLSerializerQueryUtil.XMLSerializerQueryUtilException ex) {
            System.debug('caught ' + ex.getMessage());
        }    
    } 
    
    /**
     * No fieldset and no child relations
     * 
     * Query must be valid and result in rows
     **/ 
    testMethod static void testSimple() {
        Account testAccount = new Account(Name='Test');
        insert testAccount;
        
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(testAccount.getSOBjectType(),'','');
                
        List<SObject> results = util.executeQuery(testAccount.id);
        
        // Must return the 1 account
        System.Assert(!results.isEmpty(),'Expected 1 item');

    }
    
    /**
     * Default fieldset and with child relations
     * 
     * Query must be valid and result in rows
     **/ 
    testMethod static void testWithChild() {
        Account testAccount = new Account(Name='Test');
        insert testAccount;
        
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(testAccount.getSOBjectType(),'','Contacts,Cases');
                
        List<SObject> results = util.executeQuery(testAccount.id);
        
        // Must return the 1 account
        System.Assert(!results.isEmpty(),'Expected 1 item');

    }
    
     /**
     * Default fieldset and with child relations
     * 
     * Query must be valid and result in rows
     **/ 
    testMethod static void testWithFieldSetOverrideAndChild() {
        Account testAccount = new Account(Name='Test');
        insert testAccount;
        
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(testAccount.getSOBjectType(),'eApp','Contacts,Cases');
                
        List<SObject> results = util.executeQuery(testAccount.id);
        
        // Must return the 1 account
        System.Assert(!results.isEmpty(),'Expected 1 item');

    }
    
    testMethod static void testXSDGeneration() {
        Account testAccount = new Account(Name='Test');
        insert testAccount;
        
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(testAccount.getSOBjectType(),'','Cases,Contacts');
        
        String xsdString = util.generateXSD();
        
        System.Debug(xsdString);  
    }



}