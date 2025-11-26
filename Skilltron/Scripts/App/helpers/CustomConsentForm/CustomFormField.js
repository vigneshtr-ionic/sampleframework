export const getTeacherFormFieldConfig = (t) => {
    return [
        {
            name: "teacherName",
            label: t("customConsentForm.teacherName"),
            placeholder: t("customConsentForm.teacherNamePlaceholder"),
            type: "text",
            isRequired: true,
        },
        {
            name: "contactNumber",
            label: t("customConsentForm.contactNumber"),
            placeholder: t("customConsentForm.contactNumberPlaceholder"),
            type: "number",
            isRequired: true,
            maxLength: 10,
        },
        {
            name: "traineeCount",
            label: t("customConsentForm.traineeCount"),
            placeholder: t("customConsentForm.traineeCountPlaceholder"),
            type: "number",
            isRequired: true,
            minValue: 0,
        },
        {
            name: "overallTraineeCount",
            label: t("customConsentForm.overallTraineeCount"),
            placeholder: t("customConsentForm.overallTraineeCountPlaceholder"),
            type: "number",
            isRequired: false,
            minValue: 0,
        },
    ];
};
