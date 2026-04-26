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
    public static final String TEST_ACCOUNT_NAME = 'Test';
    
    testMethod static void testConstructorNoChild() {
        Account testAccount = createTestAccount();
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(testAccount.getSOBjectType(),'','');
        System.Assert(util!=null,'Initialized successfully');
    }
    testMethod static void testConstructorWithChildren() {
        Account foo = new Account();
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(foo.getSOBjectType(),'','Contacts,Cases');
        System.Assert(util!=null,'Initialized successfully');
    }

    testMethod static void testConstructorWithBadChildren() {
        Account testAccount = createTestAccount();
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
           new XMLSerializerQueryUtil(null,null,null);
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
        Account testAccount = createTestAccount();
        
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
        Account testAccount = createTestAccount();
        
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
        Account testAccount = createTestAccount();
        
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(testAccount.getSOBjectType(),'eApp','Contacts,Cases');
                
        List<SObject> results = util.executeQuery(testAccount.id);
        
        // Must return the 1 account
        System.Assert(!results.isEmpty(),'Expected 1 item');

    }
    
    testMethod static void testXSDGeneration() {
        Account testAccount = createTestAccount();
        
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(testAccount.getSOBjectType(),'','Cases,Contacts');
        
        String xsdString = util.generateXSD();
        
        System.Debug(xsdString);
        
        // Make sure you can parse the generated XSD
        DOM.Document doc = new Dom.Document();
        doc.load(xsdString);
        
        DOM.XmlNode schema = doc.getRootElement();
        System.debug(format(schema));

        System.assert(schema.getName()=='schema' 
                      && schema.getNamespace()==XMLSerializerQueryUtil.XMLSCHEMA_NS,'expected schema node> xs:schema');
        
        DOM.XMLNode root = schema.getChildElement('element', XMLSerializerQueryUtil.XMLSCHEMA_NS);
        System.debug(format(root));
        System.assert(root!=null 
                      && root.getName()=='element'
                      && root.getNamespace()==XMLSerializerQueryUtil.XMLSCHEMA_NS
                      && root.getAttribute('name',null)=='Root','Expected schema.xs:element(Root)');
        
        DOM.XMLNode complexType = root.getChildElement('complexType', XMLSerializerQueryUtil.XMLSCHEMA_NS);
        System.debug(format(complexType));
        System.assert(complexType!=null 
                      && complexType.getName()=='complexType'
                      && complexType.getNamespace()==XMLSerializerQueryUtil.XMLSCHEMA_NS,'Expected xs:complexType element');

    }
    
    private static String format(DOM.XMLNode node) {
        if (node==null) return '(null)';
        
        String ns = node.getNamespace();
        String prefix = node.getPrefixFor(ns);
        String tag = (String.isEmpty(prefix) ? '' : prefix + ':') + node.getName();

        
        String retVal = '<' + tag ;
        
        for (Integer i=0; i < node.getAttributeCount(); i++) {
            String key = node.getAttributeKeyAt(i);
            String value = node.getAttributeValue(key,null);
            retVal += ' ' + key;
            retVal += '="' + value +'"';
        }
        retVal += ' >';
        return retVal;

    }
    
    private static Account createTestAccount() {
        Account testAccount = new Account(Name=TEST_ACCOUNT_NAME);
        insert testAccount;
        return testAccount;
    }

}