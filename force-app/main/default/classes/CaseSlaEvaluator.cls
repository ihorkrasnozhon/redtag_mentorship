public with sharing class CaseSlaEvaluator {

    public enum SlaStatus {
        ON_TRACK,
        AT_RISK,
        BREACHED
    }

    public class MilestoneData {
        public Datetime startDate;
        public Datetime targetDate;
        public Boolean isViolated;

        public MilestoneData(
            Datetime startDate,
            Datetime targetDate,
            Boolean isViolated
        ) {
            this.startDate = startDate;
            this.targetDate = targetDate;
            this.isViolated = isViolated;
        }
    }

    public class Result {
        public SlaStatus status;
        public Boolean shouldEscalate;
        public Long elapsedBusinessMinutes;
        public Long remainingBusinessMinutes;

        public Result(
            SlaStatus status,
            Boolean shouldEscalate,
            Long elapsedBusinessMinutes,
            Long remainingBusinessMinutes
        ) {
            this.status = status;
            this.shouldEscalate = shouldEscalate;
            this.elapsedBusinessMinutes = elapsedBusinessMinutes;
            this.remainingBusinessMinutes = remainingBusinessMinutes;
        }
    }

    public static Result evaluate(
        Case caseRecord,
        CaseMilestone milestone,
        Id businessHoursId,
        Datetime now
    ) {
        MilestoneData data = new MilestoneData(
            milestone.StartDate,
            milestone.TargetDate,
            milestone.IsViolated
        );

        return evaluate(
            caseRecord,
            data,
            businessHoursId,
            now
        );
    }

    public static Result evaluate(
        Case caseRecord,
        MilestoneData milestone,
        Id businessHoursId,
        Datetime now
    ) {
        Long elapsedMilliseconds = BusinessHours.diff(
            businessHoursId,
            milestone.startDate,
            now
        );

        Long remainingMilliseconds = BusinessHours.diff(
            businessHoursId,
            now,
            milestone.targetDate
        );

        Long totalMilliseconds = BusinessHours.diff(
            businessHoursId,
            milestone.startDate,
            milestone.targetDate
        );

        Long elapsedMinutes = elapsedMilliseconds / 60000;
        Long remainingMinutes = remainingMilliseconds / 60000;

        if (milestone.isViolated || remainingMilliseconds <= 0) {
            return new Result(
                SlaStatus.BREACHED,
                true,
                elapsedMinutes,
                remainingMinutes
            );
        }

        Decimal remainingPercent = 0;

        if (totalMilliseconds > 0) {
            remainingPercent =
                ((Decimal) remainingMilliseconds / totalMilliseconds) * 100;
        }

        Decimal proximityThreshold;

        if (caseRecord.Priority == 'High') {
            proximityThreshold = 50;
        } else if (caseRecord.Priority == 'Medium') {
            proximityThreshold = 30;
        } else {
            proximityThreshold = 20;
        }

        Boolean closeToTarget =
            remainingPercent <= proximityThreshold;

        Long ageMilliseconds = BusinessHours.diff(
            businessHoursId,
            caseRecord.LastModifiedDate,
            now
        );

        Long ageMinutes = ageMilliseconds / 60000;

        Boolean inactiveTooLong = ageMinutes >= 60;

        Boolean shouldEscalate =
            closeToTarget &&
            (
                caseRecord.Priority == 'High' ||
                inactiveTooLong
            );

        if (closeToTarget) {
            return new Result(
                SlaStatus.AT_RISK,
                shouldEscalate,
                elapsedMinutes,
                remainingMinutes
            );
        }

        return new Result(
            SlaStatus.ON_TRACK,
            false,
            elapsedMinutes,
            remainingMinutes
        );
    }
}