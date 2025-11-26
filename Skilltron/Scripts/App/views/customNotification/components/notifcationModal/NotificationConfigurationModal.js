import React, { Component } from "react";
import PropTypes from "prop-types";
import ConfigurationMenu from "../notificationConfiguration/configurationPanel/ConfigurationMenu";
import ConfigurationPanel from "../notificationConfiguration/configurationPanel/ConfigurationPanel";
import ConfigurationFooter from "../notificationConfiguration/configurationPanel/ConfigurationFooter";
import { ConfigurationPanelViewType } from "../../enum/ConfigurationMenuType";
import { getMandatoryFieldsStatus } from "../../helper/UtilsHelper";
import NotificationModalViewType from "../../enum/NotificationModalViewType";

class NotificationConfigurationModal extends Component {
    constructor(props) {
        super(props);
        const { moduleData, modalViewType } = props;
        const moduleType = moduleData?.moduleType;

        let defaultConfigId = ConfigurationPanelViewType.RECIPIENTS;
        let stepMap = new Map([
            [1, ConfigurationPanelViewType.RECIPIENTS],
            [2, ConfigurationPanelViewType.EMAIL_MESSAGE],
            [3, ConfigurationPanelViewType.SETTINGS],
        ]);
        if (moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM) {
            defaultConfigId = ConfigurationPanelViewType.SETTINGS;
            stepMap = new Map([
                [1, ConfigurationPanelViewType.SETTINGS],
                [2, ConfigurationPanelViewType.EMAIL_MESSAGE],
                [3, ConfigurationPanelViewType.RECIPIENTS],
            ]);
        }
        let completedSteps = new Set([1]);
        if(modalViewType === NotificationModalViewType.EDIT_NOTIFICATION) {
            completedSteps = new Set([1, 2, 3]);
        }
        this.stepMap = stepMap;
        this.state = {
            selectedConfigId: defaultConfigId,
            stepNo: 1,
            completedSteps: completedSteps,
        };
    }

    saveConfiguration = () => {
        const { modalViewType, createCustomNotification, updateCustomNotification, notificationData, onModalClose } = this.props;

        if (modalViewType === NotificationModalViewType.ADD_NOTIFICATION) {
            const payload = { ...notificationData, isEnabled: true };
            createCustomNotification(payload);
        } else {
            updateCustomNotification(notificationData, true);
        }
        onModalClose();
    };

    onStepChange = (nextStep) => {
        const { stepNo, completedSteps } = this.state;
        if (nextStep > stepNo && this.isSubmitBtnDisabled()) {
            return;
        } else {
            completedSteps.add(nextStep);
            this.setState({
                selectedConfigId: this.stepMap.get(nextStep),
                stepNo: nextStep,
                completedSteps: new Set(completedSteps)
            });
        }
    };

    onNextStep = () => {
        const { stepNo } = this.state;
        if(this.stepMap.size === stepNo) {
            this.saveConfiguration();
        } else {
            this.onStepChange(stepNo + 1);
        }
    };

    isSubmitBtnDisabled = () => {
        const { selectedConfigId } = this.state;
        const { notificationData, managerTypes, moduleData } = this.props;
        const result = getMandatoryFieldsStatus(selectedConfigId, notificationData, managerTypes, moduleData.moduleType);
        return result.isEmpty;
    };

    render() {
        const { selectedConfigId, stepNo, completedSteps } = this.state;
        const { moduleData } = this.props;

        return (
            <div className="notification-configuration-view">
                <div className="configuration-container">
                    <ConfigurationMenu
                        selectedConfigId={selectedConfigId}
                        onStepChange={this.onStepChange}
                        moduleData={moduleData}
                        completedSteps={completedSteps}
                    />
                    <ConfigurationPanel
                        {...this.props}
                        selectedConfigId={selectedConfigId}
                    />
                </div>
                <ConfigurationFooter
                    {...this.props}
                    onNextStep={()=>this.onNextStep()}
                    isSubmitBtnDisabled={this.isSubmitBtnDisabled()}
                    isLastStep={this.stepMap.size === stepNo}
                />
            </div>
        );
    }
}

NotificationConfigurationModal.propTypes = {
    moduleData: PropTypes.object.isRequired,
    notificationData: PropTypes.object.isRequired,
    managerTypes: PropTypes.arrayOf(PropTypes.shape({
        managerTypeId: PropTypes.number,
        managerTypeName: PropTypes.string
    })).isRequired,
    modalViewType: PropTypes.oneOf([
        NotificationModalViewType.ADD_NOTIFICATION,
        NotificationModalViewType.EDIT_NOTIFICATION
    ]).isRequired,
    createCustomNotification: PropTypes.func.isRequired,
    updateCustomNotification: PropTypes.func.isRequired,
    onModalClose: PropTypes.func.isRequired
};

export default NotificationConfigurationModal;
