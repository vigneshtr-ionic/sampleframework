import TrainerAccessibilityValidationHelper from "./TrainerAccessibilityValidationHelper";

class TrainerNavigationHelper {
    static getModuleUrlForTrainer(moduleData, user) {
        const {
            moduleId,
            moduleTypeId,
            skillId,
            skillName,
            programId,
            programName,
        } = moduleData;
        const { skillPermissions } = user;
        const urlParams = {
            skillId: skillId,
            skillName: skillName,
            programId: programId,
            programName: programName,
            skillPermissions: skillPermissions,
        };
        const urlMeta =
            Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(
                urlParams
            );
        let urlPath = "";
        switch (moduleTypeId) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                urlPath = "selfpaced";
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                urlPath = "classroom";
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                urlPath = "module";
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                urlPath = "mooc";
                break;
            default:
                console.error("INVALID MODULE TYPE {0}".format(moduleTypeId));
                return;
        }
        return "/{0}/create/{1}/{2}/{3}/{4}".format(
            urlPath,
            skillId,
            moduleId,
            moduleTypeId,
            urlMeta
        );
    }

    static async navigateToTrainerModuleScreen (moduleData, user, openInNewTab) {
        const { moduleId, skillId } = moduleData;
        const accessibility = await TrainerAccessibilityValidationHelper.canTrainerAccessThisModule(moduleId,skillId);
        if (!accessibility) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("admin.administrationView.accessabilityNoPermission"),
                okButtonClickHandler: Utils.emptyFn,
            });
        } else {
            const targetUrl = this.getModuleUrlForTrainer(moduleData, user);
            if (openInNewTab) {
                window.open("{0}/#!{1}".format(window.location.origin, targetUrl));
            } else {
                Skilltron.app.AppHelper.fire(
                    "corporateflow:navigateToTrainerModuleScreen",
                    Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
                    targetUrl
                );
            }
        }
    }
}

export default TrainerNavigationHelper;
