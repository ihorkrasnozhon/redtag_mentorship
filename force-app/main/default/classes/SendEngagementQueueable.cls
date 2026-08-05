public with sharing class SendEngagementQueueable implements Queueable, Database.AllowsCallouts {
    private Set<Id> engagementIds;

    public SendEngagementQueueable(Set<Id> engagementIds) {
        this.engagementIds  =engagementIds;
    }

    public void execute(QueueableContext qc) {
        DeliveryIntegrationService.sendEngagementToDelivery(this.engagementIds);
    }
}