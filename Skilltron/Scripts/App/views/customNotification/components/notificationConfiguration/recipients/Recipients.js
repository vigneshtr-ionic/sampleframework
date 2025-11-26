import React from "react";
import PropTypes from "prop-types";
import RecipientProgress from "./RecipientProgress";
import RecipientManager from "./RecipientManager";
import PanelWrapper from "../configurationPanel/PanelWrapper";
import { getManagerCCOptions, getRecipientProgressOptions } from "../../../helper/ConstantsHelper";
import { RecipientProgressType } from "../../../enum/RecipientsType";
import { getRecipientProgressEmptyText } from "../../../helper/UtilsHelper";
import Banner from "../../../../../components/Banner";

const Recipients = (props) => {
    const { notificationData, onNotificationChange, managerTypes = [] } = props;

    const handleRecipientsManager = (e, option) => {
        e.stopPropagation();

        const managerIds = new Set(notificationData.recipientManagers || []);
        if (e.target.checked) {
            managerIds.add(option.managerId);
        } else {
            managerIds.delete(option.managerId);
        }

        const updatedManagers = Array.from(managerIds);
        const updatedRecipient = {
            ...notificationData.recipient,
            cc: {
                ...notificationData.recipient.cc,
                manager: updatedManagers
            }
        };

        const updatedData = { ...notificationData, recipientManagers: updatedManagers, recipient: updatedRecipient };
        onNotificationChange(updatedData);
    };

    const handleRecipientProgress = (e, option) => {
        e.stopPropagation();

        const progressIds = new Set(notificationData.recipientProgress || []);
        if (e.target.checked) {
            progressIds.add(option.progressId);
        } else {
            progressIds.delete(option.progressId);
        }

        const progressIdsArray = Array.from(progressIds);
        const updatedRecipient = {
            ...notificationData.recipient,
            to: {
                ...notificationData.recipient.to,
                moduleProgress: progressIdsArray.length === 2 ? RecipientProgressType.BOTH : (progressIdsArray[0] || "")
            }
        };

        const updatedData = { ...notificationData, recipientProgress: progressIdsArray, recipient: updatedRecipient };
        onNotificationChange(updatedData);
    };

    const renderErrorText = () => {
        let errorText =  getRecipientProgressEmptyText(notificationData);
        return <div className="error-text">{errorText}</div>;
    };

    const renderRecipientManager = () => {
        if (!managerTypes || managerTypes.length === 0) {
            return null;
        }

        const managerCCOptions = getManagerCCOptions(managerTypes, notificationData.recipientManagers);
        return (
            <div className="manager-ctr flex-column">
                <div className="manager-cc-label header-label">
                    {S.getLocaleText(
                        "customizedNotification.notificationConfigurationPopup.recipients.ccOnEmailLabel"
                    )}
                </div>
                <RecipientManager managerCCOptions={managerCCOptions} handleRecipientsManager={handleRecipientsManager} />
            </div>
        );
    };

    // enable this once multi rule creation is added
    const renderRecipientsProgress = () => {
        const { moduleProgress = {} } = notificationData?.recipient?.to || {};
        const recipientProgressOptions = getRecipientProgressOptions(moduleProgress);
        return (
            <div className="progress-ctr flex-column">
                <div className="based-on-progress-label header-label">
                    {S.getLocaleText(
                        "customizedNotification.notificationConfigurationPopup.recipients.basedOnProgressLabel"
                    )}
                    <span className="required-star-icon">*</span>
                </div>
                <RecipientProgress recipientProgressOptions={recipientProgressOptions} handleRecipientProgress={handleRecipientProgress} />
                {renderErrorText()}
            </div>
        );
    };

    const renderHeaderText = () => {
        return S.getLocaleText(
            "customizedNotification.notificationConfigurationPopup.recipients.recipientsContentHeader"
        );
    };

    const renderBanner = () => {
        const bannerMsg = S.getLocaleText(
            "customizedNotification.notificationConfigurationPopup.emailToLearnerBannerMessage"
        );
        return <Banner bannerMsg={bannerMsg} ctrCls={"custom-notification-ctr recipient-setting-info"}/>
    }

    const renderContent = () => {
        const { moduleData } = props;
        const isClassroom = moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        return (
            <div className="recipient-ctr flex-column">
                {!isClassroom && renderBanner()}
                {renderRecipientManager()}
            </div>
        );
    };

    return (
        <PanelWrapper
            renderHeader={renderHeaderText}
            renderContent={renderContent}
        />
    );
};

Recipients.propTypes = {
    notificationData: PropTypes.object.isRequired,
    onNotificationChange: PropTypes.func.isRequired,
    managerTypes: PropTypes.array
};

Recipients.defaultProps = {
    managerTypes: []
};

export default Recipients;
