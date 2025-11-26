import React, { Component, PropTypes } from "react";
import PanelWrapper from "../configurationPanel/PanelWrapper";
import DisprzTextArea from "../../../../../components/disprz-components/TextArea/DisprzTextArea";
import {
    getPersonalizedEmail,
    getMandatoryFieldsStatus,
    getEmailBodyErrorText,
    getEmailSubjectErrorText,
    getManagerPlaceholdersKeys,
    getAllPlaceholderMappings
} from "../../../helper/UtilsHelper";

class EmailMessage extends Component {
    constructor(props) {
        super(props);
        this.emailBodyRef = null;
        this.emailSubjectRef = null;
        this.state = {
            showPreview: false,
            selectionStart: null,
            selectionEnd: null,
            isEmailBodyActive: false
        };
    }

    handleTextSelect = (e) => {
        this.setState({
            selectionStart: e.target.selectionStart,
            selectionEnd: e.target.selectionEnd,
        });
    };

    togglePreviewState = () => {
        const { selectedConfigId, notificationData, managerTypes, moduleData } = this.props;
        const result = getMandatoryFieldsStatus(selectedConfigId, notificationData, managerTypes, moduleData.moduleType);
        if (result.isEmpty) {
            return;
        } else {
            this.setState((prevState) => ({
                showPreview: !prevState.showPreview,
            }));
        }
    };

    handleEmailSubject = (e) => {
        const { notificationData, onNotificationChange } = this.props;
        e.preventDefault();
        e.stopPropagation();
        const value = e.currentTarget.value;
        const updateData = { ...notificationData, subject: value };
        onNotificationChange(updateData);
    };

    handleEmailBody = (value) => {
        const { notificationData, onNotificationChange } = this.props;
        const updateData = { ...notificationData, body: value };
        onNotificationChange(updateData);
    };

    handleTemplateClick = (string) => {
        const { isEmailBodyActive } = this.state;
        const activeElement = isEmailBodyActive ? this.emailBodyRef : this.emailSubjectRef;
        const valueToInsert = `{{${string}}}`;
        const { notificationData, onNotificationChange } = this.props;
        const { selectionStart, selectionEnd } = this.state;
        const originalValue = isEmailBodyActive ? notificationData.body : notificationData.subject || '';
        let updatedText = '';

        if (
            activeElement &&
            selectionStart != null &&
            selectionEnd != null &&
            selectionStart === selectionEnd
        ) {
            updatedText =
                originalValue.substring(0, selectionStart) +
                valueToInsert +
                originalValue.substring(selectionEnd);

            setTimeout(() => {
                const newCursorPos = selectionStart + valueToInsert.length;
                activeElement.focus();
                activeElement.setSelectionRange(newCursorPos, newCursorPos);
            }, 0);
        } else {
            updatedText = originalValue + valueToInsert;
        }

        const updateData = { ...notificationData };
        if (isEmailBodyActive) {
            updateData.body = updatedText;
        } else {
            updateData.subject = updatedText;
        }
        onNotificationChange(updateData);
    };

    renderEmailSubjectField = () => {
        const { notificationData, managerTypes, moduleData } = this.props;
        const errorMessage = getEmailSubjectErrorText(notificationData, managerTypes, moduleData.moduleType);
        const errorCls = errorMessage ? "input-field-error" : "";

        return (
            <div className="email-message-field">
                <div className="message-subject">
                    <span className="message-subject-label">
                        {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailSubjectTitle")}
                    </span>
                    <span className="required-star-icon">*</span>
                </div>
                <input
                    type="text"
                    id="email-subject-input"
                    ref={(ref) => { this.emailSubjectRef = ref; }}
                    onFocus={() => this.setState({ isEmailBodyActive: false })}
                    onChange={this.handleEmailSubject}
                    onSelect={this.handleTextSelect}
                    value={notificationData.subject}
                    className={`message-text-field ${errorCls}`}
                    placeholder={S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.subjectPlaceholder")}
                />
                <div className="error-text">{errorMessage}</div>
            </div>
        );
    };

    renderEmailBodyField = () => {
        const { notificationData, managerTypes, moduleData } = this.props;
        const errorMessage = getEmailBodyErrorText(notificationData, managerTypes, moduleData.moduleType);
        const errorCls = errorMessage ? "input-field-error" : "";

        return (
            <DisprzTextArea
                uniqueId={1716379965290}
                isRequired={true}
                title={S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailBodyTitle")}
                ctrCls={`message-text-area ${errorCls}`}
                onChange={(value) => this.handleEmailBody(value)}
                initialValue={notificationData.body}
                errorMessage={errorMessage}
                placeholder={S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.bodyPlaceholder")}
            />
        );
    };

    renderNewEmailBodyField = () => {
        const { notificationData, managerTypes, moduleData } = this.props;
        const errorMessage = getEmailBodyErrorText(notificationData, managerTypes, moduleData.moduleType);
        const errorCls = errorMessage ? "input-field-error" : "";

        return [
            <div key="email-message-field" className="email-message-field">
                <div className="message-subject">
                    <span className="message-subject-label">
                        {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailBodyTitle")}
                    </span>
                    <span className="required-star-icon">*</span>
                </div>
            </div>,
            <div key="message-text-area" className="message-text-area">
                <textarea
                    id="email-body-textarea"
                    ref={(ref) => { this.emailBodyRef = ref; }}
                    onFocus={() => this.setState({ isEmailBodyActive: true })}
                    className={errorCls}
                    value={notificationData.body}
                    onChange={(e) => this.handleEmailBody(e.target.value)}
                    onSelect={this.handleTextSelect}
                    placeholder={S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.bodyPlaceholder")}
                    rows={5}
                />
                <div className="error-text">{errorMessage}</div>
            </div>,
        ];
    };

    renderGuide = () => {
        const { managerTypes = [] } = this.props;
        let guideText = S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailMessageGuide");
        if (managerTypes?.length > 0) {
            const placeholders = getManagerPlaceholdersKeys(managerTypes);
            guideText += S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.managerPlaceholder").format(placeholders);
        }
        return (
            <div className="email-configure-guide">
                {guideText}
            </div>
        );
    };

    renderPreviewButton = () => {
        const { showPreview } = this.state;
        const { selectedConfigId, notificationData, managerTypes, moduleData } = this.props;
        const result = getMandatoryFieldsStatus(selectedConfigId, notificationData, managerTypes, moduleData.moduleType);
        const isPreviewDisabled = result.isEmpty;
        const previewDisabledCtrCls = isPreviewDisabled ? "cta-disabled" : "preview-btn";

        if (!showPreview) {
            return (
                <div className="preview-button-ctr">
                    <AppButton
                        disabled={isPreviewDisabled}
                        buttonCls={`app-footer-button ${previewDisabledCtrCls}`}
                        buttonLabel={S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.previewButtonLabel")}
                        clickHandler={this.togglePreviewState}
                    />
                </div>
            );
        }
        return null;
    };

    renderBackToDraftButton = () => {
        const { showPreview } = this.state;
        if (showPreview) {
            return (
                <AppButton
                    buttonCls="app-footer-button back-to-draft-btn"
                    buttonLabel={S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.backToDraftButtonLabel")}
                    clickHandler={this.togglePreviewState}
                />
            );
        }
        return null;
    };

    renderHeaderContent = () => {
        const { showPreview } = this.state;
        const headerLabel = showPreview
            ? "customizedNotification.notificationConfigurationPopup.emailMessage.emailMessagePreviewHeader"
            : "customizedNotification.notificationConfigurationPopup.emailMessage.emailMessageDraftHeader";
        return (
            <div className="email-header-content">
                <div className="header-label">{S.getLocaleText(headerLabel)}</div>
                {this.renderBackToDraftButton()}
            </div>
        );
    };

    renderPreviewContent = () => {
        const { notificationData = {}, moduleData = {}, managerTypes = [] } = this.props;
        const sanitizedText = getPersonalizedEmail(notificationData.body, moduleData, managerTypes);
        return (
            <div className="email-preview-ctr">
                <span
                    className="email-preview-content"
                    dangerouslySetInnerHTML={{ __html: sanitizedText }}
                />
            </div>
        );
    };

    renderTemplateStrings = () => {
        const { notificationData } = this.props;
        const placeholders = getAllPlaceholderMappings(this.props.managerTypes, notificationData.settings?.startedOn);
        return (
            <div className="email-template-strings">
                {placeholders.map(([key, label]) => (
                    <AppButton
                        key={key}
                        buttonCls="secondary-button"
                        buttonLabel={T.curateTerms(label)}
                        clickHandler={() => this.handleTemplateClick(key)}
                        buttonIconCls="add-icon"
                        isNewIcon={true}
                    />
                ))}
            </div>
        );
    };

    renderDraftContent = () => {
        const isILTModule = this.props.moduleData?.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        return (
            <div className="email-message-ctr">
                {this.renderEmailSubjectField()}
                {isILTModule ? this.renderNewEmailBodyField() : this.renderEmailBodyField()}
                <div className="email-preview-guide flex-column">
                    {isILTModule ? this.renderTemplateStrings() : this.renderGuide()}
                    {this.renderPreviewButton()}
                </div>
            </div>
        );
    };

    render() {
        const { showPreview } = this.state;
        return (
            <PanelWrapper
                renderHeader={this.renderHeaderContent}
                renderContent={
                    showPreview
                        ? this.renderPreviewContent
                        : this.renderDraftContent
                }
            />
        );
    }
}

EmailMessage.propTypes = {
    notificationData: PropTypes.object.isRequired,
    onNotificationChange: PropTypes.func.isRequired
};

export default EmailMessage;
