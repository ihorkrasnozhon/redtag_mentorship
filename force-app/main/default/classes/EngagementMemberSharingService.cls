public without sharing class EngagementMemberSharingService {
    
    public static void handleStaffingInsert(List<Engagement_Member__c> newEngagementList) {
        createEngagementRecords(newEngagementList);
    }

    public static void handleStaffingDelete(List<Engagement_Member__c> newEngagementList) {
        deleteEngagementRecords(newEngagementList);
    }

    public static void handleStaffingUpdate(List<Engagement_Member__c> newEngagementList, Map<Id, Engagement_Member__c> oldEngagementMap) {
        updateEngagementRecords(newEngagementList, oldEngagementMap);
    }

    public static void updateEngagementRecords(List<Engagement_Member__c> newEngagementList, Map<Id, Engagement_Member__c> oldEngagementMap) {
        if(newEngagementList.isEmpty()){
            return;
        }

        List<Engagement_Member__c> membersToDeleteShares = new List<Engagement_Member__c>();
        List<Engagement_Member__c> membersToAddShares = new List<Engagement_Member__c>();

        for (Engagement_Member__c newMember: newEngagementList) {
            Engagement_Member__c oldMember = oldEngagementMap.get(newMember.Id);

            if(newMember.User__c!=oldMember.User__c || newMember.Access_Level__c != oldMember.Access_Level__c) {
                membersToDeleteShares.add(oldMember);
                membersToAddShares.add(newMember);
            }
        }
        deleteEngagementRecords(membersToDeleteShares);
        createEngagementRecords(membersToAddShares);
    }

    private static void deleteEngagementRecords(List<Engagement_Member__c> newEngagementList) {
       if(newEngagementList.isEmpty()){
            return;
        }

        Set<Id> engagementIds = new Set<Id>();
        Set<Id> usersToDelete = new Set<Id>();


        for(Engagement_Member__c engagementMember_i : newEngagementList) {
            engagementIds.add(engagementMember_i.Engagement__c);
            usersToDelete.add(engagementMember_i.User__c);
        }

        if(engagementIds.isEmpty() || usersToDelete.isEmpty()) {
            return;
        }

        List<Engagement__Share> sharesToDelete = [SELECT Id FROM Engagement__Share WHERE ParentId IN :engagementIds AND UserOrGroupId IN :usersToDelete AND RowCause =: Schema.Engagement__Share.RowCause.Partner_Access__c];
    
        if(!sharesToDelete.isEmpty()) {
            delete sharesToDelete;
        }
    }

    private static void createEngagementRecords(List<Engagement_Member__c> newEngagementList) {
        if(newEngagementList.isEmpty()){
            return;
        }

        List<Engagement__Share> engagementShareList = new List<Engagement__Share>();

        for(Engagement_Member__c engagementMember_i : newEngagementList) {

            Engagement__Share engagementShare = new Engagement__Share();
            engagementShare.ParentId = engagementMember_i.Engagement__c;
            engagementShare.UserOrGroupId = engagementMember_i.User__c;
            engagementShare.RowCause = Schema.Engagement__Share.RowCause.Partner_Access__c;

            if(engagementMember_i.Access_Level__c == 'Consultant') {
                engagementShare.AccessLevel = 'Read';
            } else {
                engagementShare.AccessLevel = 'Edit';
            }

            engagementShareList.add(engagementShare);
        }

        insert engagementShareList;
    }
}