/**
 * Functional test for the XMLSerializerQueryUtil
 * 
 * @author Bobby White
 * @company Salesforce.com
 * @email bobby.white@salesforce.com
 * @date June 20, 2016
 **/
@istest
public class XMLSerializer_FTest {
    testmethod public static void testParentOnly() {
        final String TYPE_NAME = 'Account';
        List<Account> testAccts = new List<Account>();
        Account testAccount = new Account(Name='Test',Description='This is a test description');
        insert testAccount;
        
        testAccts.add(testAccount);
        
        
        XMLSerializer_Test.createTestContacts(testAccount);
        XMLSerializer_Test.createTestCases(testAccts);
        
        Test.startTest();
        
        XMLSerializerQueryUtil util = new XMLSerializerQueryUtil(testAccount.id.getSOBjectType(),'','Contacts,Cases');
                
        List<Account> results = (List<Account>) util.executeQuery(testAccount.id);
        
        XMLSerializer serializer = new XMLSerializer();
        serializer.serialize(results);
        
        Dom.Document doc = serializer.getDom();
        
        System.debug(doc.toXMLString());
        
        // Explicitly Verify the DOM hierarchy
        System.AssertEquals(doc.getRootElement().getName(),'Root','Expected to find Root named Root');
        System.Assert(doc.getRootElement().getChildElement(TYPE_NAME,null)!=null,'Expected to Find Account element');
        System.Assert(doc.getRootElement().getChildElement(TYPE_NAME,null)
                      .getChildElement('Name',null)!=null,'Expected to find Root.Account.Name');
        System.Assert(doc.getRootElement().getChildElement(TYPE_NAME,null)
                      .getChildElement('Description',null)!=null,'Expected to find Root.Account.Description');
        System.Assert(doc.getRootElement().getChildElement(TYPE_NAME,null)
                      .getChildElement('Cases',null)!=null,'Expected to find Root.Account.Cases');
        System.Assert(doc.getRootElement().getChildElement(TYPE_NAME,null)
                      .getChildElement('Contacts',null)!=null,'Expected to find Root.Account.Contacts');
        
        Test.stopTest();

    }
}