/**
 * Unit tests for the JSON serializer suite.
 *
 * @author Bobby White
 * @date   2026-04-26
 **/
@isTest
public class JSONSerializer_Test {

    public static final Integer NUM_TEST_ACCOUNTS = 3;
    public static final String  TEST_WEBSITE      = 'www.acme.com';
    public static final Date    TEST_DATE         = Date.newInstance(2017, 11, 15);
    public static final String  TEST_COLORS       = 'Red;Green;Blue';

    // ─── DataTypeHelper tests ─────────────────────────────────────────────────

    @isTest
    static void testHelperLabel() {
        Account a = new Account(Name = 'Acme');
        Schema.DescribeSObjectResult d = Account.SObjectType.getDescribe();
        JSONSerializerDataTypeHelper h = new JSONSerializerDataTypeHelper(d, 'Name');
        System.assertNotEquals(null, h.getFieldLabel(), 'Label should not be null');
        System.assertNotEquals('', h.getFieldLabel(),   'Label should not be empty');
    }

    @isTest
    static void testHelperFormatsNativeTypes() {
        Schema.DescribeSObjectResult d = Account.SObjectType.getDescribe();

        JSONSerializerDataTypeHelper boolHelper =
            new JSONSerializerDataTypeHelper(d, 'IsCustomerPortal');
        Object boolVal = boolHelper.formatValue(true);
        System.assert(boolVal instanceof Boolean, 'Expected Boolean');

        JSONSerializerDataTypeHelper revHelper =
            new JSONSerializerDataTypeHelper(d, 'AnnualRevenue');
        Object revVal = revHelper.formatValue(1234567.89);
        System.assert(revVal instanceof Decimal, 'Expected Decimal');
    }

    @isTest
    static void testHelperMvPicklistSplit() {
        Schema.DescribeSObjectResult d = Account.SObjectType.getDescribe();
        JSONSerializerDataTypeHelper h =
            new JSONSerializerDataTypeHelper(d, 'Favorite_Colors__c');
        System.assert(h.isMultiSelectPickList(), 'Expected MVPL field');

        List<String> values = h.splitMultiPicklist(TEST_COLORS);
        System.assertEquals(3, values.size(), 'Expected 3 colors');
        System.assertEquals('Red',   values[0], 'First color mismatch');
        System.assertEquals('Green', values[1], 'Second color mismatch');
        System.assertEquals('Blue',  values[2], 'Third color mismatch');
    }

    @isTest
    static void testHelperDateFormat() {
        Schema.DescribeSObjectResult d = Account.SObjectType.getDescribe();
        JSONSerializerDataTypeHelper h =
            new JSONSerializerDataTypeHelper(d, 'RenewalDate__c');
        Object formatted = h.formatValue(TEST_DATE);
        System.assert(formatted instanceof String, 'Expected String for date');
        System.assert(((String) formatted).startsWith('2017-11-15'), 'Date format mismatch');
    }

    // ─── Serializer core tests ─────────────────────────────────────────────────

    @isTest
    static void testSerializeSolo() {
        Account a = new Account(Name = 'Acme', AnnualRevenue = 5000000.00, Type = 'Customer');

        Test.startTest();
        String output = new JSONSerializer().serialize(a);
        Test.stopTest();

        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(output);
        List<Object> records = (List<Object>) root.get('records');
        System.assertEquals(1, records.size(), 'Expected 1 record');

        Map<String, Object> acctNode = (Map<String, Object>) records[0];
        System.assertEquals('Account', acctNode.get('_type'), 'Type mismatch');
        System.assertNotEquals(null, acctNode.get('Account Name'), 'Expected label key "Account Name"');
        System.assertEquals(null, acctNode.get('_id'), 'Id should be absent by default');
    }

    @isTest
    static void testSerializeWithIdOption() {
        List<Account> accounts = [SELECT Id, Name FROM Account LIMIT 1];
        System.assert(!accounts.isEmpty(), 'Need test accounts');

        JSONSerializer.JSONSerializerOptions opts = new JSONSerializer.JSONSerializerOptions();
        opts.includeId = true;

        Test.startTest();
        String output = new JSONSerializer(opts).serialize(accounts[0]);
        Test.stopTest();

        Map<String, Object> root    = (Map<String, Object>) JSON.deserializeUntyped(output);
        List<Object>        records = (List<Object>) root.get('records');
        Map<String, Object> acctNode = (Map<String, Object>) records[0];

        System.assertNotEquals(null, acctNode.get('_id'), 'Expected _id to be present');
        System.assertEquals((String) accounts[0].Id, (String) acctNode.get('_id'), 'Id mismatch');
    }

    @isTest
    static void testSerializeWithFieldMap() {
        List<Account> accounts = [SELECT Id, Name, AnnualRevenue FROM Account LIMIT 1];
        System.assert(!accounts.isEmpty(), 'Need test accounts');

        JSONSerializer.JSONSerializerOptions opts = new JSONSerializer.JSONSerializerOptions();
        opts.includeFieldMap = true;

        Test.startTest();
        String output = new JSONSerializer(opts).serialize(accounts[0]);
        Test.stopTest();

        Map<String, Object> root     = (Map<String, Object>) JSON.deserializeUntyped(output);
        List<Object>        records  = (List<Object>) root.get('records');
        Map<String, Object> acctNode = (Map<String, Object>) records[0];
        Map<String, Object> fieldMap = (Map<String, Object>) acctNode.get('_fieldMap');

        System.assertNotEquals(null, fieldMap, 'Expected _fieldMap to be present');
        // "Account Name" label should map to "Name" API name
        System.assertEquals('Name', (String) fieldMap.get('Account Name'), 'Field map entry mismatch');
    }

    @isTest
    static void testSerializeCollection() {
        List<Account> accounts = [SELECT Id, Name, Description FROM Account LIMIT :NUM_TEST_ACCOUNTS];
        System.assert(!accounts.isEmpty(), 'Need test accounts');

        Test.startTest();
        String output = new JSONSerializer().serialize(accounts);
        Test.stopTest();

        Map<String, Object> root    = (Map<String, Object>) JSON.deserializeUntyped(output);
        List<Object>        records = (List<Object>) root.get('records');
        System.assertEquals(accounts.size(), records.size(), 'Record count mismatch');
    }

    @isTest
    static void testSerializeNestedChildren() {
        Account parent = [SELECT Id FROM Account WHERE Id IN (SELECT AccountId FROM Contact) LIMIT 1];
        Account withChildren = [SELECT Id, Name, Description,
                                       (SELECT Name, Email FROM Contacts)
                                  FROM Account WHERE Id = :parent.Id];

        Test.startTest();
        String output = new JSONSerializer().serialize(withChildren);
        Test.stopTest();

        Map<String, Object> root     = (Map<String, Object>) JSON.deserializeUntyped(output);
        List<Object>        records  = (List<Object>) root.get('records');
        Map<String, Object> acctNode = (Map<String, Object>) records[0];

        List<Object> contacts = (List<Object>) acctNode.get('Contacts');
        System.assertNotEquals(null, contacts, 'Expected Contacts child list');
        System.assert(!contacts.isEmpty(), 'Expected at least one Contact');

        Map<String, Object> firstContact = (Map<String, Object>) contacts[0];
        System.assertEquals('Contact', firstContact.get('_type'), 'Child type mismatch');
    }

    @isTest
    static void testSerializeMvPicklist() {
        List<Account> accounts = [SELECT Id, Favorite_Colors__c FROM Account
                                   WHERE Favorite_Colors__c != null LIMIT 1];
        System.assert(!accounts.isEmpty(), 'Need account with Favorite_Colors__c set');

        Test.startTest();
        String output = new JSONSerializer().serialize(accounts[0]);
        Test.stopTest();

        Map<String, Object> root     = (Map<String, Object>) JSON.deserializeUntyped(output);
        List<Object>        records  = (List<Object>) root.get('records');
        Map<String, Object> acctNode = (Map<String, Object>) records[0];

        // Find the MVPL field by any key that holds a List
        Boolean foundList = false;
        for (String key : acctNode.keySet()) {
            if (acctNode.get(key) instanceof List<Object>) {
                Object firstEntry = ((List<Object>) acctNode.get(key))[0];
                if (firstEntry instanceof String) {
                    foundList = true;
                    break;
                }
            }
        }
        System.assert(foundList, 'Expected a multi-select picklist serialized as a JSON array');
    }

    // ─── QueryUtil tests ──────────────────────────────────────────────────────

    @isTest
    static void testQueryUtilReturnsRecords() {
        Account a = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        JSONSerializerQueryUtil util = new JSONSerializerQueryUtil(
            Schema.Account.SObjectType, '', '');
        List<SObject> results = util.executeQuery(a.Id);
        Test.stopTest();

        System.assert(!results.isEmpty(), 'Expected at least one result');
    }

    @isTest
    static void testQueryUtilInvalidChildRelThrows() {
        Boolean threw = false;
        try {
            JSONSerializerQueryUtil util = new JSONSerializerQueryUtil(
                Schema.Account.SObjectType, '', 'NonExistentRelation__r');
            util.executeQuery([SELECT Id FROM Account LIMIT 1].Id);
        } catch (JSONSerializerQueryUtil.JSONSerializerQueryUtilException ex) {
            threw = true;
        }
        System.assert(threw, 'Expected exception for invalid child relationship');
    }

    @isTest
    static void testQueryUtilNullTypeThrows() {
        Boolean threw = false;
        try {
            new JSONSerializerQueryUtil(null, '', '');
        } catch (JSONSerializerQueryUtil.JSONSerializerQueryUtilException ex) {
            threw = true;
        }
        System.assert(threw, 'Expected exception for null SObjectType');
    }

    // ─── Invocable tests ──────────────────────────────────────────────────────

    @isTest
    static void testInvocableHappyPath() {
        Account a = [SELECT Id FROM Account LIMIT 1];

        JSONSerializerInvocable.JSONSerializerRequest req =
            new JSONSerializerInvocable.JSONSerializerRequest();
        req.recordId      = a.Id;
        req.objectApiName = 'Account';
        req.childRelations = 'Contacts';
        req.fieldSetName   = '';
        req.includeId       = true;
        req.includeFieldMap = true;

        Test.startTest();
        List<JSONSerializerInvocable.JSONSerializerResult> results =
            JSONSerializerInvocable.serialize(
                new List<JSONSerializerInvocable.JSONSerializerRequest>{ req });
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Expected 1 result');
        System.assert(results[0].success, 'Expected success');
        System.assertNotEquals(null, results[0].jsonOutput, 'Expected JSON output');

        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(results[0].jsonOutput);
        System.assertNotEquals(null, root.get('records'), 'Expected records key');
    }

    @isTest
    static void testInvocableBadObjectName() {
        JSONSerializerInvocable.JSONSerializerRequest req =
            new JSONSerializerInvocable.JSONSerializerRequest();
        req.recordId      = [SELECT Id FROM Account LIMIT 1].Id;
        req.objectApiName = 'NoSuchObject__xyz';

        Test.startTest();
        List<JSONSerializerInvocable.JSONSerializerResult> results =
            JSONSerializerInvocable.serialize(
                new List<JSONSerializerInvocable.JSONSerializerRequest>{ req });
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Expected 1 result');
        System.assert(!results[0].success, 'Expected failure for bad object name');
        System.assertNotEquals(null, results[0].errorMessage, 'Expected error message');
    }

    // ─── Test data setup ──────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < NUM_TEST_ACCOUNTS; i++) {
            accounts.add(new Account(
                Name             = 'Test Account ' + i,
                Description      = 'Description ' + i,
                AnnualRevenue    = 1000000.00 * (i + 1),
                Type             = 'Customer',
                Website          = TEST_WEBSITE,
                RenewalDate__c   = TEST_DATE,
                Favorite_Colors__c = TEST_COLORS,
                IsCustomerPortal = false
            ));
        }
        insert accounts;

        List<Contact> contacts = new List<Contact>();
        for (Account a : accounts) {
            contacts.add(new Contact(FirstName = 'Test', LastName = 'Contact',
                                     Email = 'test@acme.com', AccountId = a.Id));
        }
        insert contacts;
    }
}
