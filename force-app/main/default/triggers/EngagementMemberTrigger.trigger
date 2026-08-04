trigger EngagementMemberTrigger on Engagement_Member__c (after insert, after update, after delete) {
    if (Trigger.isAfter) {
        if (Trigger.isInsert || Trigger.isUpdate) {
            EngagementMemberSharingService.handleStaffingUpsert(Trigger.new);
        }
        if(Trigger.isDelete) {
            EngagementMemberSharingService.handleStaffingDelete(Trigger.old);
        }
    }
}