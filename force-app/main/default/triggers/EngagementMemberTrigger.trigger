trigger EngagementMemberTrigger on Engagement_Member__c (after insert, after update, after delete) {
    if (Trigger.isAfter) {
        if (Trigger.isInsert) {
            EngagementMemberSharingService.handleStaffingInsert(Trigger.new);
        }
        if (Trigger.isUpdate) {
            EngagementMemberSharingService.handleStaffingUpdate(Trigger.new, Trigger.oldMap);
        }
        if(Trigger.isDelete) {
            EngagementMemberSharingService.handleStaffingDelete(Trigger.old);
        }
    }
}