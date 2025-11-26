export const getDefaultTemplateConfig = (templateCount) => {
    return {
        "templateId": 0,
        "name": `Certificate Template ${templateCount + 1}`,
        "thumbnailImageUrl": " ",
        "templateUrl": "",
        "designConfiguration": {
            "heading": " Heading",
            "body": "This is to certify that \n{userName} \n\nhas successfully completed the course on \n{moduleName} on {completionDate}",
            "logoImageUrl": "",
            "signatureImageUrl": "",
            "backgroundImageUrl": null,
            "signingAuthorityName": " ",
            "bodyTextAlignment": "center",
            "isConfigured": true,
            "logoImageConfiguration": {
                "width": 0,
                "height": 0,
                "left": 0,
                "top": 365
            },
            "signatureImageConfiguration": {
                "left": 535,
                "top": 340,
                "width": 0,
                "height": 0
            },
            "signingAuthorityNameConfiguration": {
                "left": 535,
                "top": 360,
                "width": 100,
                "height": 0
            },
            "headerTextConfiguration": {
                "left": 329,
                "top": 47,
                "width": 61,
                "height": 23
            },
            "bodyTextConfiguration": {
                "left": 318,
                "top": 139,
                "width": 297,
                "height": 91
            },
            "fontConfiguration": {},
            "uniqueId": null,
            "dateFormat": null,
            "courseId": 0,
            "grades": []
        }
    };
};