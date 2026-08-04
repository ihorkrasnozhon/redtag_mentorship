/**
 * This class contains unit tests for validating the behavior of Apex classes
 * and triggers.
 *
 * Unit tests are class methods that verify whether a particular piece
 * of code is working properly. Unit test methods take no arguments,
 * commit no data to the database, and are flagged with the testMethod
 * keyword in the method definition.
 *
 * All test methods in an org are executed whenever Apex code is deployed
 * to a production org to confirm correctness, ensure code
 * coverage, and prevent regressions. All Apex classes are
 * required to have at least 75% code coverage in order to be deployed
 * to a production org. In addition, all triggers must have some code coverage.
 * 
 * The @isTest class annotation indicates this class only contains test
 * methods. Classes defined with the @isTest annotation do not count against
 * the org size limit for all Apex scripts.
 *
 * See the Apex Language Reference for more information about Testing and Code Coverage.
 */
@isTest
private class EngagementMemberSharingServiceTest {

    @TestSetup
static void setupData() {
    User adminUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

    System.runAs(adminUser) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User consultant1 = new User(
            FirstName = 'Consultant',
            LastName = 'One',
            Email = 'consultant1@testorg.com',
            Username = 'consultant1_' + DateTime.now().getTime() + '@testorg.com',
            Alias = 'ccons1',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );

        User consultant2 = new User(
            FirstName = 'Consultant',
            LastName = 'Two',
            Email = 'consultant2@testorg.com',
            Username = 'consultant2_' + DateTime.now().getTime() + '@testorg.com',
            Alias = 'ccons2',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );

        User unstaffedConsultant = new User(
            FirstName = 'Unstaffed',
            LastName = 'User',
            Email = 'unstaffed@testorg.com',
            Username = 'unstaffed_' + DateTime.now().getTime() + '@testorg.com',
            Alias = 'cunstaff',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );

        insert new List<User>{ consultant1, consultant2, unstaffedConsultant };

        PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Interviewer' LIMIT 1];
        
        List<PermissionSetAssignment> psas = new List<PermissionSetAssignment>();
        psas.add(new PermissionSetAssignment(AssigneeId = consultant1.Id, PermissionSetId = ps.Id));
        psas.add(new PermissionSetAssignment(AssigneeId = consultant2.Id, PermissionSetId = ps.Id));
        psas.add(new PermissionSetAssignment(AssigneeId = unstaffedConsultant.Id, PermissionSetId = ps.Id));
        insert psas;
    }

    Engagement__c engagement = new Engagement__c(Name = 'Test Sharing Engagement');
    insert engagement;
}

    @isTest
    static void testEngagementSharingRules() {
        User consultant1 = [SELECT Id FROM User WHERE Alias = 'ccons1' LIMIT 1];
        User consultant2 = [SELECT Id FROM User WHERE Alias = 'ccons2' LIMIT 1];
        User unstaffedUser = [SELECT Id FROM User WHERE Alias = 'cunstaff' LIMIT 1];
        Engagement__c eng = [SELECT Id, Name, OwnerId FROM Engagement__c LIMIT 1];

        System.runAs(unstaffedUser) {
            List<Engagement__c> visibleEngagements = [SELECT Id FROM Engagement__c WHERE Id = :eng.Id];
            System.assertEquals(0, visibleEngagements.size(), 'Unstaffed user should not see engagements.');
        }

        Engagement_Member__c member1 = new Engagement_Member__c(
            Engagement__c = eng.Id,
            User__c = consultant1.Id,
            Access_Level__c = 'Consultant'
        );

        Engagement_Member__c member2 = new Engagement_Member__c(
            Engagement__c = eng.Id,
            User__c = consultant2.Id,
            Access_Level__c = 'Lead'
        );

        Test.startTest();
        insert new List<Engagement_Member__c>{ member1, member2 };
        Test.stopTest();

        System.runAs(consultant1) {
            List<Engagement__c> visibleEngagements = [SELECT Id, Name FROM Engagement__c WHERE Id = :eng.Id];
            System.assertEquals(1, visibleEngagements.size(), 'Staffed consultant should be able to query the engagement.');
        }

        System.runAs(consultant2) {
            eng.Name = 'Updated by Editor';
            Database.SaveResult sr = Database.update(eng, false);
            System.assert(sr.isSuccess(), 'Editor (Lead) should be able to update the record.');
        }

        System.runAs(consultant1) {
            eng.Name = 'Updated by Reader';
            Database.SaveResult sr = Database.update(eng, false);
            System.assert(!sr.isSuccess(), 'Reader (Consultant) should NOT be able to update the record.');
        }

        eng.OwnerId = consultant2.Id;
        update eng;

        System.runAs(consultant1) {
            List<Engagement__c> visibleEngagements = [SELECT Id FROM Engagement__c WHERE Id = :eng.Id];
            System.assertEquals(1, visibleEngagements.size(), 'Changing owner should keep Apex-managed share intact for Consultant 1.');
        }

        delete member2;

        System.runAs(consultant1) {
            List<Engagement__c> visibleEngagements = [SELECT Id FROM Engagement__c WHERE Id = :eng.Id];
            System.assertEquals(1, visibleEngagements.size(), 'Removing Consultant 2 should not affect Consultant 1 access.');
        }

        delete member1;

        System.runAs(consultant1) {
            List<Engagement__c> visibleEngagements = [SELECT Id FROM Engagement__c WHERE Id = :eng.Id];
            System.assertEquals(0, visibleEngagements.size(), 'Removing staffing should completely remove access for Consultant 1.');
        }
    }
}