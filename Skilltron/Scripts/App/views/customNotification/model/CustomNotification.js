import { RecipientProgressType } from "../enum/RecipientsType";
import { getDefaultSubject, getDefaultBody, getDefaultSettings, getDefaultRecipient } from "../helper/ConstantsHelper";
import { parseAndSetFrequencyAndValue } from "../helper/UtilsHelper";

class CustomNotification {
    constructor(config, moduleId, parentModuleId, user, moduleType) {
        config = config || {};
        this.id = config?.id || "";
        this.createdOn = config?.createdOn || "";
        this.updatedOn = config?.updatedOn || "";
        this.createdBy = config?.createdBy || 0;
        this.isEnabled = config?.isEnabled || false;
        this.moduleId = config?.moduleId || moduleId;
        this.subject = config?.subject || getDefaultSubject(moduleType);
        this.body = config?.body ? String.lineBreakToNewline(config.body) : getDefaultBody(moduleType);
        this.recipient = config?.recipient || getDefaultRecipient();
        this.settings = config?.settings || getDefaultSettings(null, moduleType);
        this.metadata = config?.metadata || null;
        this.recipientProgress = [];
        this.recipientManagers = [...this.recipient?.cc?.manager] || [];
        this.frequencySetting = {};
        this.language = user.userPreferredLanguage || "en";

        this.init();
    }

    init() {
        /* Commenting this for now as this is not needed */

        // if(this.recipient?.to?.moduleProgress === RecipientProgressType.BOTH){
        //     this.recipientProgress = [];
        //     this.recipientProgress.push(RecipientProgressType.IN_PROGRESS)
        //     this.recipientProgress.push(RecipientProgressType.NOT_STARTED)
        // }else{
        //     this.recipientProgress = this.recipient?.to?.moduleProgress ? [this.recipient?.to?.moduleProgress] : []
        // }
        this.recipient.to.moduleProgress = RecipientProgressType.BOTH
        this.recipientProgress = [];
        this.recipientProgress.push(RecipientProgressType.IN_PROGRESS)
        this.recipientProgress.push(RecipientProgressType.NOT_STARTED)

        const days = this.settings.days.toString();
        this.settings = {...this.settings, days};
        this.frequencySetting = parseAndSetFrequencyAndValue(this.settings);
    }

}

export default CustomNotification;
