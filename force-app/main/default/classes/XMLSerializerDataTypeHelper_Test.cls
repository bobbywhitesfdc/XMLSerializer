@isTest
public class XMLSerializerDataTypeHelper_Test {
    
    testMethod static void testConstructorNullDescribe() {
        try {
            XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(null,null);
            System.Assert(false,'Constructor failed to throw initialization exception');
        } catch (XMLSerializerDataTypeHelper.XMLSDHelperException ex) {
            System.Assert(true,'Expected exception caught');
        }
    }
    
    testMethod static void testConstructorBadFieldname() {
        try {
            Account testAcct = new Account(Name='Test');

            XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testAcct.getSObjectType().getDescribe()
                                                                                 ,'badFieldName');
            System.Assert(false,'Constructor failed to throw initialization exception');
        } catch (XMLSerializerDataTypeHelper.XMLSDHelperException ex) {
            System.Assert(true,'Expected exception caught');
        }
    }

    testMethod static void testXMLTypeString() {
        final String FIELDNAME = 'Name';
        final String TESTVALUE = 'Test';
        Account testAcct = new Account(Name=TESTVALUE);
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testAcct.getSObjectType().getDescribe()
                                                                             ,FIELDNAME);
        
        Map<String, Object> fieldsToValue = testAcct.getPopulatedFieldsAsMap();
        System.AssertEquals(helper.formatValue(fieldsToValue.get(FIELDNAME)),TESTVALUE);

        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_STRING,'Expected xs:string');
        System.Assert(!helper.isEnumeration(),'Expected isEnumeration=false');
        System.Assert(!helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=false');

    }
    
    testMethod static void testDate() {
        final String FIELDNAME = 'ActivityDate';
        final String TESTVALUE = '1964-11-15';
        Task testObj = new Task(Subject='White',ActivityDate=Date.newInstance(1964, 11, 15));
        insert testObj;
        
        testObj = [SELECT Id,Subject,ActivityDate From Task Where Id = :testObj.id];
        
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testObj.getSObjectType().getDescribe()
                                                                             ,FIELDNAME);
        
        Map<String, Object> fieldsToValue = testObj.getPopulatedFieldsAsMap();
        System.AssertEquals(helper.formatValue(fieldsToValue.get(FIELDNAME)),TESTVALUE);
        
        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_DATE,'Expected xs:date');
        System.Assert(!helper.isEnumeration(),'Expected isEnumeration=false');
        System.Assert(!helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=false');

    }

    testMethod static void testSingleValuedPickList() {
        final String FIELDNAME = 'Type';
        final String TESTVALUE = 'Customer';
        Account testAcct = new Account(Name='Acme',Type=TESTVALUE);
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testAcct.getSObjectType().getDescribe()
                                                                             ,FIELDNAME);
        
        Map<String, Object> fieldsToValue = testAcct.getPopulatedFieldsAsMap();
        System.AssertEquals(helper.formatValue(fieldsToValue.get(FIELDNAME)),TESTVALUE);
        
        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_STRING,'Expected xs:string');
        System.Assert(helper.isEnumeration(),'Expected isEnumeration=true');
        System.Assert(!helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=false');
        
        Set<String> pickListValues = new Set<String>();
        for(String current : helper.getEnumerationValues()) {
           pickListValues.add(current); 
        }
        System.Assert(pickListValues.contains('Customer'),'Expected to find Customer');
        System.Assert(pickListValues.contains('Partner'),'Expected to find Partner');
        System.Assert(pickListValues.contains('Prospect'),'Expected to find Prospect');
        
    }
    
    testMethod static void testMultiSelectPickList() {
        final String FIELDNAME = 'Favorite_Colors__c';
        final String TESTVALUE = 'Red;Green;Blue';
        Account testAcct = new Account(Name='Acme',Favorite_Colors__c=TESTVALUE);
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testAcct.getSObjectType().getDescribe()
                                                                             ,FIELDNAME);
        
        Map<String, Object> fieldsToValue = testAcct.getPopulatedFieldsAsMap();
        System.AssertEquals(helper.formatValue(fieldsToValue.get(FIELDNAME)),TESTVALUE);
        
        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_STRING,'Expected xs:string');
        System.Assert(helper.isEnumeration(),'Expected isEnumeration=true');
        System.Assert(helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=true');

    }
    
    testMethod static void testDatetime() {
        final String FIELDNAME = 'CreatedDate';
        Date testDate = Date.newInstance(2016, 06, 26);
        Time testTime = Time.newInstance(10, 15, 30, 0);
        
        Contact testObj = new Contact(LastName='DeMille');
        insert testObj;
        
        Contact testObj2 = [SELECT Id, LastName, CreatedDate FROM Contact LIMIT 1];
        
        String fullValue = testObj2.CreatedDate.format(XMLSerializerDataTypeHelper.DTM_FORMAT);
        String expected = fullValue.left(19); // trim off the precision past Seconds

        
        
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testObj.getSObjectType().getDescribe()
                                                                             ,FIELDNAME);
        
        Map<String, Object> fieldsToValue = testObj2.getPopulatedFieldsAsMap();
        System.AssertEquals(helper.formatValue(fieldsToValue.get(FIELDNAME)),expected);
        
        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_DATETIME,'Expected xs:datetime');
        System.Assert(!helper.isEnumeration(),'Expected isEnumeration=false');
        System.Assert(!helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=false');
    }

    testMethod static void testBoolean() {
        final String FIELDNAME = 'HasOptedOutOfEmail';
        final String TESTVALUE = 'true';
        Contact testObj = new Contact(FirstName='Albert',LastName='Einstein',HasOptedOutOfEmail=true);
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testObj.getSObjectType().getDescribe()
                                                                             ,FIELDNAME);
        
        Map<String, Object> fieldsToValue = testObj.getPopulatedFieldsAsMap();
        System.AssertEquals(helper.formatValue(fieldsToValue.get(FIELDNAME)),TESTVALUE);
        
        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_BOOLEAN,'Expected xs:boolean');
        System.Assert(!helper.isEnumeration(),'Expected isEnumeration=false');
        System.Assert(!helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=false');
        System.AssertEquals(helper.getMinCardinality(),'1','Expected MinCardinality=1 (required)');
    }
    
    testMethod static void testDecimal() {
        Account testAcct = new Account(Name='Test');
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testAcct.getSObjectType().getDescribe()
                                                                             ,'AnnualRevenue');
        
        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_DECIMAL,'Expected xs:decimal');
        System.Assert(!helper.isEnumeration(),'Expected isEnumeration=false');
        System.Assert(!helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=false');
        System.AssertEquals(helper.getMinCardinality(),'0','Expected MinCardinality=0 (optional)');
    }
    
    testMethod static void testLong() {
        Campaign testCampaign = new Campaign(Name='Test');
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testCampaign.getSObjectType().getDescribe()
                                                                             ,'NumberOfLeads');
        
        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_LONG,'Expected xs:long');
        System.Assert(!helper.isEnumeration(),'Expected isEnumeration=false');
        System.Assert(!helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=false');
        System.AssertEquals(helper.getMinCardinality(),'1','Expected MinCardinality=1 (required)');
    }
    
    testMethod static void testEmail() {
        Contact testContact = new Contact(LastName='Fish', FirstName='Dori',Email='dori@pixar.com');
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testContact.getSObjectType().getDescribe()
                                                                             ,'Email');
        
        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_URI,'Expected xs:uri');
        System.Assert(!helper.isEnumeration(),'Expected isEnumeration=false');
        System.Assert(!helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=false');
        System.AssertEquals(helper.getMinCardinality(),'0','Expected MinCardinality=1 (optional)');
    }
    
    testMethod static void testURL() {
        Account testAcct = new Account(Name='Acme',Website='www.acme.com');
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testAcct.getSObjectType().getDescribe()
                                                                             ,'Website');
        
        System.AssertEquals(helper.getXMLType(),XMLSerializerDataTypeHelper.XSD_URI,'Expected xs:uri');
        System.Assert(!helper.isEnumeration(),'Expected isEnumeration=false');
        System.Assert(!helper.isMultiSelectPickList(),'Expected isMultiSelectPickList=false');
        System.AssertEquals(helper.getMinCardinality(),'0','Expected MinCardinality=1 (optional)');
    }




    
    testMethod static void testMaxCardinality() {
        Account testAcct = new Account(Name='Test');
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testAcct.getSObjectType().getDescribe()
                                                                             ,'IsCustomerPortal');
        
        System.AssertEquals(helper.getMaxCardinality(),'1','Expected MaxCardinality=1');
    }
    
    testMethod static void testSyntheticListName() {
        Account testAcct = new Account(Name='Test');
        XMLSerializerDataTypeHelper helper = new XMLSerializerDataTypeHelper(testAcct.getSObjectType().getDescribe()
                                                                             ,'Favorite_Colors__c');
        
        System.AssertEquals(helper.getSyntheticListName()
                            ,'Favorite_Colors__c_mvpl'
                            ,'Expected Favorite_Colors__c_mvpl GOT: ' + helper.getSyntheticListName());
    }




    
    

}