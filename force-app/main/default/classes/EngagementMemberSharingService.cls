public without sharing class EngagementMemberSharingService {
    
    public static void handleStaffingUpsert(List<Engagement_Member__c> newEngagementList) {
        sharingEngagementRecords(newEngagementList);
    }

    public static void handleStaffingDelete(List<Engagement_Member__c> newEngagementList) {
        deleteEngagementRecords(newEngagementList);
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

    private static void sharingEngagementRecords(List<Engagement_Member__c> newEngagementList) {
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