/**
 * Apex controller backing the LWC parent/child + pub-sub demos.
 * Prefixed "Lwc" (not "ApexBasics"/"ApexAsync") so it groups with the LWC topic when searching.
 */
public with sharing class LwcAccountController {
    @AuraEnabled(cacheable = true)
    public static List<Account> getAccounts() {
        return [
            SELECT Id, Name, Industry, AnnualRevenue
            FROM Account
            WITH USER_MODE
            ORDER BY Name
            LIMIT 50
        ];
    }

    // The one place in this demo that performs real DML - you can't demo "editing
    // an Account refreshes a datatable elsewhere" without an actual edit.
    @AuraEnabled
    public static void updateAccountName(Id accountId, String newName) {
        if (String.isBlank(newName)) {
            throw new AuraHandledException('Account name cannot be blank.');
        }
        Account acc = new Account(Id = accountId, Name = newName);
        update as user acc;
    }

    @AuraEnabled(cacheable = true)
    public static List<Contact> getContacts(Id accountId) {
        return [
            SELECT Id, Name, Email
            FROM Contact
            WHERE AccountId = :accountId
            WITH USER_MODE
            ORDER BY LastName
            LIMIT 50
        ];
    }

    public Boolean hasContacts { get; private set; }
    public LwcAccountController(ApexPages.StandardController controller) { 
        Id accountId = controller.getId();
        this.hasContacts = ![SELECT Id FROM Contact WHERE AccountId = :accountId LIMIT 1].isEmpty();
    }

}
