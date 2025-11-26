Utils.namespace("Skilltron.model");

Skilltron.model.Program = (function () {
    var ProgramClass = function (programData) {
        programData = programData || {};
        this.programId = programData.programId || 0;
        this.name = programData.name || "";
        this.description = programData.description || "";
        this.imageUrl = programData.imageUrl || "";//"Images/EmptySkillPoster.png";
        this.skillCount = programData.skillCount || 0;
        this.deliveryModel = programData.deliveryModel || 0;
        this.programCategoryId = programData.programCategoryId || 0; // Default Category ID is 0
        this.programCategoryName=programData.programCategoryName || "";
        this.authorUserId=programData.authorUserId || 0;
        this.updatedOn=programData.updatedOn || "";
        this.isAccessible=programData.isAccessible || false;
    };

    Utils.extend(ProgramClass.prototype, {
        isNew: function () {
            return this.programId === 0;
        },

        isNameValid: function () {
            return this.name.length > 0 && this.name.trim() !== "";
        },

        setProgramId: function (programId) {
            this.programId = programId;
        },

        setProgramCategoryID: function (programCategoryId) {
            this.programCategoryId = programCategoryId;
        },

        setName: function (name) {
            this.name = name;
        },

        setDescription: function (description) {
            this.description = description;
        },

        setImageUrl: function (imageUrl) {
            this.imageUrl = imageUrl;
        },

        getPosterImage: function () {
            return Skilltron.app.SimpleFileHelper.getPosterImageUrl(this.imageUrl);
        },

        getThumbnailUrl: function () {
            return Skilltron.app.SimpleFileHelper.getThumbnailUrl(this.imageUrl);
        }
    });

    ProgramClass.getProgramsMethodName = function (userContext) {
        var apiToCall = "api/program/";
        switch (userContext) {
            case Skilltron.app.AppHelper.UserContexts.SKILLMASTER:
                apiToCall="api/program/getProgramsForTrainer";
                break;
            case Skilltron.app.AppHelper.UserContexts.LEARNER:
                apiToCall += "getProgramsForLearner";
                break;
            case Skilltron.app.AppHelper.UserContexts.TEACHER:
                apiToCall += "getProgramsForTeacher";
                break;
            case Skilltron.app.AppHelper.UserContexts.STUDENT:
                apiToCall += "getProgramsForStudent";
                break;
        }
        return apiToCall;
    };

    ProgramClass.getDefaultProgramPlaceHolderImage = function () {
        return "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/EmptyProgramPoster.png";
    };

    //// ENUMs

    ProgramClass.DeliveryModels = {
        TEACHER_LED: 1,
        ONE_IS_TO_ONE: 2,
        ONLINE_EDU: 3
    };

    return ProgramClass;
})();

module.exports = Skilltron.model.Program;
