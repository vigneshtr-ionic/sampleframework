import AppHelper from '../../../AppHelper';
import FloatingMessageBox from '../../../components/FloatingMessageBox';
import LearnerLandingPageHelper from '../../../helpers/Learner/LearnerLandingPageHelper';
import UserLicenseField from '../userdefinedfields/UserLicenseField';
import html2pdf from 'html2pdf.js'
import { renderToStaticMarkup } from "react-dom/server"
import InfoIconTooltip from "../../../components/InfoIconTooltip";
import getErrorMessage from "../../../errors/baseErrorCode";
import FileSelectionHelper from "../../../helpers/FileSelectionHelper";
import { checkIfTwoVariablesAreEqual, normalizeAdminRestrictionsData, normalizeContextPermissionsList } from '../../../helpers/UserManipulationScreenHelper';
import Toast from "../../../components/Toast";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserManipulationScreen = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired, // logged-in User
        isUserView: React.PropTypes.bool,
        disallowPasswordChange: React.PropTypes.bool,
        disallowProfileUpdate: React.PropTypes.bool,
        onCancel: React.PropTypes.func,
        onDone: React.PropTypes.func,
        onAddNewUser: React.PropTypes.func,
        isUserCreation: React.PropTypes.bool,
        fromProfile: React.PropTypes.bool,
        editedUserId: React.PropTypes.number,
        isEditUser: React.PropTypes.bool
    },

    addInAllSkills: false,
    canUpdateSkillMapping: false,

    getDefaultProps: function () {
        return {
            isUserView: false,
            disallowPasswordChange: false,
            disallowProfileUpdate: false,
            onCancel: Utils.emptyFn,
            onDone: Utils.emptyFn,
            onAddNewUser: Utils.emptyFn,
            isUserCreation: false,
            fromProfile: false,
            editedUserId: null,
            onboardingPageContext : 0
        };
    },

    getInitialState: function () {
        this.initialStateAfterRender = {}
        this.updatedUserState = {}
        var initialState = {
            viewState: 1, // 1 - Normal State, 2 - Data Saved state
            saveCompletionResult: null,
            userObject: null,
            userName: "",
            firstName: "",
            lastName: "",
            password: "",
            email: "",
            mobileNumber: "",
            userImage: "",
            profileHeadline: "",
            profileDescription: "",
            allContextsAndPermissions: [],
            allListTypeUserDefinedFields: [],
            privateDocumentLinks: [],
            profileLink: {"url": ""},
            profileUploadInProgress: false,
            profilePdfSelector: null,
            privateUploadInProgress: false,
            showDeleteConfirmation: false,
            wrongFileSelection: false,
            showPasswordEditView: false,
            showUserNameEditView: false,
            userStatus: null,
            passwordComplexityError: "",
            managerTypes: [],
            adminRestrictionsData: {},
            adminRestrictionsDataMirror: {},
            userDefinedFields: [],
            displayAdminRestrictionAlert: false,
            userNameCheckInProgress: false,
            doesNewUserNameAlreadyExist: false,
            userNameKey: new Date().valueOf(),
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            isUserProfileImageUpdated:false,
            isOnlyLearner:false,
            visualStyle : Skilltron.model.User.VisualStyles.FLAT_FANTASY
        };

        return initialState;
    },    

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind("corporateflow:updateThumbnailUrl", this.updateProfileThumbnailUrl,this);
        if (this.props.isUserCreation) {
            this.getUserDefinedFields(null);
        } else {
            this.getUserInfo();
        }
    },

    componentWillUnmount : function () {
        Skilltron.app.AppHelper.unbind("corporateflow:updateThumbnailUrl", this.updateProfileThumbnailUrl,this);
    },

    updateProfileThumbnailUrl : function (thumbnailUrl, style) {
            this.setState(
                {
                    userImage : thumbnailUrl ?? this.state.userImage,
                    visualStyle : style ?? this.state.visualStyle
                }
            );
            Skilltron.app.AppHelper.hideUserAlert();
    },

    getUserInfo: function () {
        var me = this;
        let toIncludeSensitiveFields = !this.props.fromProfile && this.props.user.productPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS);
        var getUserInfoOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUserInfo/{0}?toIncludeSensitiveFields={1}".format(this.props.editedUserId, toIncludeSensitiveFields)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var userData = JSON.parse(responseText);
                userData.password = Skilltron.app.AppHelper.decodeFrom64(userData.password);
                var userToManipulate = new Skilltron.model.CorpUser(userData);
                userToManipulate.contexts = userData.contexts;
                userToManipulate.adminRestrictionsData.key = new Date().valueOf();
                userToManipulate.hasBeenEdited = true;
                me.getUserDefinedFields(userToManipulate);
            }
        });
        getUserInfoOperation.submitRequest();
    },    

    trackUserStateUpdate: function (key, newValue) {
        const originalValue = this.initialStateAfterRender[key];
        const keyExistsInUpdatedState = key in this.updatedUserState;
        if (checkIfTwoVariablesAreEqual(originalValue, newValue)) {
            if (keyExistsInUpdatedState) {
                delete this.updatedUserState[key];
            }
        } else {
            this.updatedUserState[key] = newValue;
        }
    },
    
    isOnlyLearner : function(userInfo){
        var contexts = JSON.parse(userInfo.contexts || "[]");
        if(contexts.length === 1 && contexts[0] === Skilltron.app.AppHelper.UserContexts.LEARNER){
            return true;
        }
        return false;
    },

    isImpersonateButtonDisabled: function(){
        if(this.state.userObject.email && this.state.isOnlyLearner && !this.hasUserDataChanged()){
            return false;
        }
        return true;
    },

    hasUserDataChanged : function () {
        return Object.keys(this.updatedUserState).length > 0 
    },

    impersonateUser: function(){
        Skilltron.app.AppHelper.showLoadingMask({text:S.getLocaleText('impersonate.loadingMessage').format(this.state.firstName + " " + this.state.lastName)});
        var getImpersonateUser = new Heuristix.AjaxCaller({
            serviceUrl : Skilltron.app.AppHelper.getServerUrl("api/user/impersonate/{0}".format(this.props.editedUserId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (impersonateUser) {
                var userData = JSON.parse(impersonateUser);
                Skilltron.app.AppHelper.hideLoadingMask();
                    Skilltron.app.AppHelper.fire("appflow:performLogout",userData.url);
            }
        })
            getImpersonateUser.submitRequest();
    },

    getUserDefinedFields: function (userToManipulate) {
        var me = this;
        let toIncludeSensitiveFields = this.props.user.productPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS);       
        Skilltron.app.StaticDataHelper.getUserDefinedFields(toIncludeSensitiveFields).then(function (userConfigData) {
            var metaFields = [];           
            if (userToManipulate === null) {
                metaFields = userConfigData.organizationMetaFields.map(function (field) {
                    return new Skilltron.model.UserDefinedField(Object.assign({}, field));
                }, me);
            } else {
                metaFields = userToManipulate.organizationalMetaDataFields;
            }
            var userDefinedFields = metaFields.map(function (field) {
                var selectedValue = field.fieldValue;
                if (selectedValue == null && me.props.user.isRestrictedAdminUser() && field.isListType()) {
                    var selectedField = me.props.user.restrictedAdminConfiguration.find(function (data) {
                        return data.fieldId === field.fieldId;
                    });
                    if (selectedField) {
                        var fieldObject = field.allowedValues.find(function (value) {
                            return value.listItemId === selectedField.listItemIds[0];
                        });
                        selectedValue = fieldObject.listItemId;
                    }
                }
                field.fieldValues = [selectedValue];
                return field;
            }, me)

            var allListTypeUserDefinedFields = userDefinedFields.filter(function (field) {
                return field.isListType();
            });

            userToManipulate = me.addMetaFieldsToUserObject(userDefinedFields, userToManipulate);
            
            var isOnlyLearner= me.isOnlyLearner(userToManipulate);
            const initialUserData = {
                userObject: userToManipulate,
                userName: userToManipulate.userName || "",
                firstName: userToManipulate.firstName || "",
                lastName: userToManipulate.lastName || "",
                password: userToManipulate.password || "",
                email: userToManipulate.email || "",
                mobileNumber: userToManipulate.mobileNumber || "",
                userImage: userToManipulate.userImage,
                profileHeadline: userToManipulate.profileHeadline || "",
                profileDescription: userToManipulate.profileDescription || "",
                userStatus: userToManipulate.userStatus,
                privateDocumentLinks: userToManipulate.userProfileUrlInfo.privateDocumentLinks || [],
                profileLink: userToManipulate.userProfileUrlInfo.profileDocumentLink || {"url": ""},
                adminRestrictionsData: userToManipulate.adminRestrictionsData,
                adminRestrictionsDataMirror: Object.assign({}, userToManipulate.adminRestrictionsData),
                allContextsAndPermissions: me.props.isUserCreation ? me.resetCheckedPermissions(userConfigData.contextPermissionsList) : userConfigData.contextPermissionsList,
                allListTypeUserDefinedFields: allListTypeUserDefinedFields,
                managerTypes: userConfigData.managerTypes,
                userDefinedFields: userDefinedFields,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                isOnlyLearner:isOnlyLearner
            }
            me.setState(initialUserData);
            const {userImage,adminRestrictionsData,allContextsAndPermissions,...excludingUserImage} = initialUserData
            const normalizedAdminRestrictionData = normalizeAdminRestrictionsData(adminRestrictionsData)
            const normalizedContextPermissionsList = normalizeContextPermissionsList(allContextsAndPermissions)
            me.initialStateAfterRender =  structuredClone({...excludingUserImage,adminRestrictionsData:normalizedAdminRestrictionData,allContextsAndPermissions:normalizedContextPermissionsList})
            
        })
    },

    changeProfileLink: function (value) {
        var publicProfile = {"url": value, "consumableUrl": value};
        this.setState({
            profileLink: publicProfile
        });
    },

    showFetchingMessage: function () {
        var message = this.props.isUserCreation ? S.getLocaleText("admin.userAdministration.loadingUserCreationPage") : S.getLocaleText("admin.userAdministration.fetchingUserInfo");
        return (<div className={"col-xs-12 user-admin-section user-admin-section-profile"}>
            <div className="text-center center-message">
                <div className="loading-spinner"/>
                <br/>
                {message}
            </div>
        </div>)
    },

    showEmptyData: function () {
        return <SkilltronUI.util.AddYourFirst typeName="Users" onAdd={this.props.onAddNewUser}/>;
    },

    getHtmlContentForDownload: function() {
        var userObject = this.state.userObject;
        let content = <div className="pii-download-content">
            <div className="title">{S.getLocaleText("admin.userAdministration.userManipulationScreen.PIIDataPdf.title")}</div>
            <div className="sub-title">{S.getLocaleText("admin.userAdministration.userManipulationScreen.PIIDataPdf.generalInformationTitle")}</div>
            <hr/>
            <table>
                <tr>
                    <td className="title-column">{S.getLocaleText("admin.userAdministration.userManipulationScreen.PIIDataPdf.userNamePdfLabel")}</td>
                    <td>{userObject.userName}</td>
                </tr>
                <tr>
                    <td>{S.getLocaleText("admin.userAdministration.userManipulationScreen.firstNameLabel")}</td>
                    <td>{userObject.firstName}</td>
                </tr>
                <tr>
                    <td>{S.getLocaleText("admin.userAdministration.userManipulationScreen.lastNameLabel")}</td>
                    <td>{userObject.lastName ? userObject.lastName : "-"}</td>
                </tr>
                <tr>
                    <td>{S.getLocaleText("admin.userAdministration.userManipulationScreen.emailLabel")}</td>
                    <td>{userObject.email ? userObject.email : "-"}</td>
                </tr>
                <tr>
                    <td>{S.getLocaleText("admin.userAdministration.userManipulationScreen.mobileNumberLabel")}</td>
                    <td>{userObject.mobileNumber ? userObject.mobileNumber : "-"}</td>
                </tr>
            </table>
            <div className="sub-title">{S.getLocaleText("admin.userAdministration.userManipulationScreen.PIIDataPdf.pictureInformationTitle")}</div>
            <hr/>
            <div className="profile-label">{S.getLocaleText("admin.userAdministration.userManipulationScreen.PIIDataPdf.userProfileLabel")}</div>
            {userObject.userImage?<img className="profile-image" src={userObject.userImage}/>:"-"}
        </div>;
        // convert jsx to html element
        return renderToStaticMarkup(content)
    },

    downloadPdf: function() {
        let element = this.getHtmlContentForDownload();
        let option = {
            filename: S.getLocaleText("admin.userAdministration.userManipulationScreen.PIIDataPdf.fileName"),
            margin: [10, 10],
            width: 700,
            html2canvas: {
                useCORS: true
            },
            jsPDF: { unit: 'mm', format: 'a4', orientation: 'portrait' }
        }
        html2pdf().set(option).from(element).save();
    },

    renderPasswordField() {
        const {disallowPasswordChange, disallowProfileUpdate, isUserView, isUserCreation: isCreation,user} = this.props;
        const isPasswordSalted = this.props.user.isPasswordSalted();

        const isDisabled = ((!isCreation && isPasswordSalted) || isUserView || disallowPasswordChange || disallowProfileUpdate);
        const disableCls = disallowPasswordChange ? "disabled-element " : "";
        const inputType = isCreation || !isPasswordSalted ? "password":"text";

        let editIconProps = {
            iconCls: "",
            buttonCtrCls: "",
            clickable: false,
            clickHandler: Utils.emptyFn,
        };
        if(!isCreation && (isUserView || isPasswordSalted) && !disallowPasswordChange && (isUserView || user.hasEditUserAccess())){
            editIconProps= {
                iconCls: "icon-edit",
                buttonCtrCls: "edit-button edit-password ",
                clickable: true,
                clickHandler: this.showPasswordChangeView,
            }
        }

        return(
            <SkilltronUI.util.RequiredField
                ctrCls={`half-width password ${disableCls}`}
                invalidMessage={this.state.passwordComplexityError}
                labelItem={S.getLocaleText("admin.userAdministration.userManipulationScreen.passwordLabel")}
            >
                <SkilltronUI.util.InputWithIcon
                    inputType={inputType}
                    ctrCls={"password-field"}
                    iconCls={editIconProps.iconCls}
                    buttonCtrCls={editIconProps.buttonCtrCls}
                    clickable={editIconProps.clickable}
                    clickHandler={editIconProps.clickHandler}
                    value={this.state.password}
                    ref="passwordRef" //We are using this Ref in mixin(RequestChangeMixin) to update the state value
                    onBlur={this.validatePassword}
                    onChange={this.requestChange("password", "passwordRef")}
                    placeholder={S.getLocaleText("admin.userAdministration.userManipulationScreen.passwordPlaceholder")}
                    disabled={isDisabled}
                />
            </SkilltronUI.util.RequiredField>
        );
    },

    renderProfileHeadline(creatorEconomyAppName) {
        const profileHeadlineMaxCount = 50;
        const tooltipMsg = S.getLocaleText("admin.userAdministration.userManipulationScreen.profileHeadlineTooltipMessage")
                            .format(creatorEconomyAppName)
        return (
            <div className={"half-width profile-headline"}>
                <div className='label-with-icon'>
                    <span className="input-label-item profile-headline-label">
                        {S.getLocaleText("admin.userAdministration.userManipulationScreen.profileHeadlineLabel")}
                    </span>
                    <SkilltronUI.util.Tooltip
                        message={tooltipMsg}
                        position={Skilltron.model.PositionTypes.BOTTOM}
                        ctrCls={"profile-tooltip"}
                    >
                        <AppIcon
                            iconCls="icon-info-circle"
                            isNewIcon={true}
                            ctrCls="info-icon"
                        />
                    </SkilltronUI.util.Tooltip>
                </div>
                <input className="input-item"
                    type="text"
                    value={this.state.profileHeadline}
                    onChange={this.requestChange("profileHeadline")}
                    maxLength={profileHeadlineMaxCount}
                    disabled={this.props.disallowProfileUpdate}
                    placeholder={S.getLocaleText("admin.userAdministration.userManipulationScreen.profileHeadlinePlaceholder")}/>
                <div className="text-counter">
                    {this.state.profileHeadline.length}/{profileHeadlineMaxCount}
                </div>
            </div>
        );
    },

    renderProfileDescription(creatorEconomyAppName) {
        const profileDescriptionMaxCount = 350;
        const tooltipMsg = S.getLocaleText("admin.userAdministration.userManipulationScreen.profileHeadlineTooltipMessage")
                            .format(creatorEconomyAppName);
        return (
            <div className={"half-width profile-description"}>
                <div className="label-with-icon">
                    <span className="input-label-item profile-description-label">
                        {S.getLocaleText("admin.userAdministration.userManipulationScreen.profileDescriptionLabel")}
                    </span>
                    <SkilltronUI.util.Tooltip
                        message={tooltipMsg}
                        position={Skilltron.model.PositionTypes.BOTTOM}
                        ctrCls={"profile-tooltip"}
                    >
                        <AppIcon
                            iconCls="icon-info-circle"
                            isNewIcon={true}
                            ctrCls="info-icon"
                        />
                    </SkilltronUI.util.Tooltip>
                </div>
                <textarea className="input-item profile-description"
                    type="text"
                    value={this.state.profileDescription}
                    onChange={this.requestChange("profileDescription")}
                    maxLength={profileDescriptionMaxCount}
                    disabled={this.props.disallowProfileUpdate}
                    placeholder={S.getLocaleText("admin.userAdministration.userManipulationScreen.profileDescriptionPlaceholder")}/>
                <div className="text-counter">{this.state.profileDescription.length}/{profileDescriptionMaxCount}</div>
            </div>
        );
    },

    renderImpersonateUserButton(){
        var isSuperAdmin = this.props.user.isSuperAdmin();
        if(!this.props.isUserView && !this.props.isUserCreation && isSuperAdmin){
            return(
                <span className='impersonate-btn-container'>
                <AppButton
                buttonLabel={S.getLocaleText('impersonate.Impersonate')}
                buttonIconCls="icon-okay"
                buttonCls="secondary-button"
                clickHandler={() => this.renderImpersonateConfirmationPopup()}
                disabled={this.isImpersonateButtonDisabled()}
                />
                {this.renderImpersonateToolTip()}
                </span>
            )
        }
        else{
            return;
        }
    },

    renderImpersonateToolTip(){
        const userFullName = `"${this.state.firstName} ${this.state.lastName}"`?.trim()
        var impersonateNotDisabledMessage1 = S.getLocaleText('impersonate.tooltipMessage1').format(userFullName);
        var impersonateNotDisabledMessage2 = S.getLocaleText('impersonate.tooltipMessage2').format(`"${this.state.email}"`);
        var isSuperAdmin = this.props.user.isSuperAdmin();
        if(!this.props.isUserView && !this.props.isUserCreation && isSuperAdmin){
            return (
                <InfoIconTooltip rawHtml= {this.isImpersonateButtonDisabled() ? S.getLocaleText('impersonate.toolTipDisabledMessage') : <ul className='impersonate-tooltip'><li>{impersonateNotDisabledMessage1}</li><li>{impersonateNotDisabledMessage2}</li></ul>}/>
            )
        }
        else{
            return;
        }
    },
    
    renderPasswordEditView(){
        return <SkilltronUI.view.admin.UserPasswordChangeView
                    onCancel={this.hidePasswordChangeView}
                    onPasswordChange={this.changePassword}
                    user={this.props.user}
                    isUserView={this.props.isUserView}
                    ctrCls={this.props.isUserView ? "" : "admin-change-view"}
                    userObject={this.state.userObject}/>;
    },

    renderFormHeader() {
        const {isUserCreation, isUserView} = this.props;
        let formHeading = "";
        if (isUserView) {
            formHeading = this.props.user.isPrivacyControlEnabled()
                ? <div className="user-profile-header">
                    {S.getLocaleText("admin.userAdministration.userManipulationScreen.myInformation")}
                    <AppButton
                        buttonIconCls = "icon-download"
                        clickHandler = {this.downloadPdf}
                        buttonLabel = {S.getLocaleText("admin.userAdministration.userManipulationScreen.DownloadPIICTA")}
                        buttonCls = "download-personal-info"
                    />
                </div>
                : S.getLocaleText("admin.userAdministration.userManipulationScreen.myInformation");
        } else if (isUserCreation) {
            formHeading = S.getLocaleText("admin.userAdministration.userManipulationScreen.addNewUser");
        } else {
            formHeading = S.getLocaleText("admin.userAdministration.userManipulationScreen.particularUserInformation")
                .format(this.state.userObject.userName, this.state.userObject.userId);
        }
        return (
            <div className='parent-heading'>
                <div className="text-center form-heading top-heading">{formHeading}</div>
                <div className='impersonate'>
                    {this.renderImpersonateUserButton()}
                </div>
            </div>
        );
    },


    renderUserNameField(){
        const { isUserCreation, isUserView, disallowProfileUpdate, user } =
            this.props;
        const {
            userName,
            userObject,
            doesNewUserNameAlreadyExist,
            userNameCheckInProgress,
            firstName,
            lastName,
            userNameKey
        } = this.state;
        let invalidUserMessage = "";
        let disableUpdateCls = (disallowProfileUpdate) ? "disabled-element" : "";
        let userNameEditBtn = "";
        let generateBtn = "";
        let userNameField = (
            <input type="text" value={userName} readOnly disabled />
        );

        if (!isUserCreation && !isUserView && user.canEditUserName(userObject) && user.hasEditUserAccess()) {
            userNameEditBtn = <AppButton
                                    buttonIconCls="icon-edit"
                                    buttonCls={"edit-button edit-username "}
                                    clickHandler={this.showUserNameChangeView}/>
        }

        if(isUserCreation)
        {
            const logoConfig = LogoLoader.getLogoConfig();
            let iconCls, ctrCls = "";
            if (!userName) {
                iconCls = "icon-xxx"; // Random icon cls to display empty icon
            } else if (doesNewUserNameAlreadyExist === true) {
                iconCls += "icon-alert";
                ctrCls = "invalid-user";
                invalidUserMessage = S.getLocaleText("admin.common.alreadyExists").format(userName);
            } else {
                iconCls = "icon-correct";
            }

            userNameField = (<SkilltronUI.util.InputWithIcon
                                key={userNameKey}
                                ctrCls={ctrCls}
                                iconCls={iconCls}
                                value={userName}
                                showLoading={userNameCheckInProgress}
                                ref="userNameRef"  //We are using this Ref in mixin(RequestChangeMixin) to update the state value
                                disableAutoFill={logoConfig.isControlled === true}
                                onChange={this.updateNewUserNameField}
                                onBlur={this.validateNewUserName}
                                placeholder={S.getLocaleText("admin.userAdministration.userManipulationScreen.userNamePlaceholder")}
                            />);
            if(!user.isPIIDataEncrypted()){
                const enableGenerateBtn = !!(firstName?.trim() && lastName?.trim());
                generateBtn = (
                            <SkilltronUI.util.Tooltip
                                message={S.getLocaleText("admin.userAdministration.userManipulationScreen.generateBtnTooltip")}
                                position={Skilltron.model.PositionTypes.TOP}
                                ctrCls={"tooltip-dark"}
                                hideTooltip={enableGenerateBtn}
                            >
                                <AppButton
                                    buttonCls={`generate-btn ${invalidUserMessage ? 'with-alert': ''}`}
                                    buttonLabel="admin.userAdministration.userManipulationScreen.generate"
                                    clickHandler={this.onUserIdGenerateButtonClick}
                                    disabled={!enableGenerateBtn}/>
                            </SkilltronUI.util.Tooltip>);
            }
        }

        const ctrCls = `half-width username-field ${disableUpdateCls}`;
        return (
            <div className={ctrCls}>
                <SkilltronUI.util.RequiredField
                    invalidMessage={invalidUserMessage}
                    labelItem={S.getLocaleText("admin.userAdministration.userManipulationScreen.userNameLabel")}
                >
                    {userNameField}
                    {userNameEditBtn}
                </SkilltronUI.util.RequiredField>
                {generateBtn}
            </div>
        )
    },

    renderUserNameEditView(){
        return (
            <SkilltronUI.view.admin.UserNameChangeView
                onCancel={this.hideUserNameChangeView}
                onUserNameChange={this.changeUserName}
                user={this.props.user}
                isUserView={this.props.isUserView}
                ctrCls={"admin-change-view"}
                userObject={this.state.userObject}
            />
        );
    },

    renderSaveButton(){
        let toSave = this.isUserUpdatedToSuperAdmin() ? this.checkAndPromptAlertForSkillAddition : this.showAdminRestrictionAlert;
        return(
            <AppButton
                buttonLabel="common.saveButton"
                buttonCls={"action profile-save-button "}
                buttonIconCls="icon-save"
                clickHandler={toSave}
                disabled={!this.canSaveUser()}
                key={3}/>
        )
    },

    renderButtons(){
        const {isUserCreation, isUserView} = this.props;
        let buttons = [];
        if (this.state.viewState === 2) {
            buttons.push(
                <AppButton
                    buttonLabel="common.doneButton"
                    buttonIconCls="icon-okay"
                    clickHandler={this.signalSaveCompletion}
                    key={1}/>);
        } else {
            buttons.push(
                <AppButton
                    buttonLabel="common.cancelButton"
                    buttonCls="secondary-button"
                    buttonIconCls="icon-close-delete"
                    clickHandler={this.props.onCancel}
                    key={2}/>);
            if (!isUserCreation) {
                if(this.props.fromProfile){
                    buttons.push(this.renderSaveButton());
                }
                else if(this.props.user.hasEditUserAccess()){
                    buttons.push(this.renderSaveButton());
                }
            }
            else {
                buttons.push(
                    <AppButton
                        buttonLabel="common.createButton"
                        buttonCls={"action profile-create-button "}
                        buttonIconCls="icon-add"
                        clickHandler={this.checkAndPromptAlertForSkillAddition}
                        disabled={!this.canSaveUser()}
                        key={4}/>);
            }
        }

        let formCls = `col-xs-12 col-sm-offset-1 col-sm-10 col-lg-offset-2 col-lg-8 data-input-form user-profile-form admin ${isUserView ? 'user-view': ''}`;

        return (
            <div className={formCls + " button-container text-center user-form-button-container"}>
                {buttons}
            </div>
        )
    },


    renderPIIMessage(){
        const piiMessageDetails = AppHelper.getPIIFloatingMessageDetails();
        return (<FloatingMessageBox
                ctrCls= "pii-message-add-user"
                type= "info"
                messageTitle={piiMessageDetails.messageTitle}
                message={piiMessageDetails.message}
                includeDefinition={true}
                definitionTitle={piiMessageDetails.definitionTitle}
                definition={piiMessageDetails.definition}
            />);
    },

    renderCTAForStyleAndImageSelection(showAdd,pageContext) {
        return   <div className='container-cta'>
        <div className='edit-cta' onClick={() => {
            this.setState({
                onboardingPageContext : pageContext
            })
        }}>
             <AppIcon
                   iconCls={showAdd ? "profile-add-icon" : "profile-edit-icon"}
                   isNewIcon={true}
                   ctrCls="profile-edit-icon"

                />
            <div className=''>{showAdd ? S.getLocaleText("common.add") : S.getLocaleText("common.edit") }</div>
        </div>
    </div>
    },

    renderVisualStyleSection(){
        const visualstyle = this.props.user.getVisualStyle();

        const selectIcon = {
            "Flat Fantasy": "Images/profile/FlatfantasyImg.png",
            "Mystic Brush": "Images/profile/MysticBrushIcon.png",
        };
        const iconSrc = selectIcon[visualstyle] || "";
        return (
            <div className='v2-profile-img-section'>
                <div className='profile-img-details'>
                    <div className='style-img'>
                        <img src={iconSrc} /> {/* Use your actual icon path */}
                    </div>
                    <div className='profile-img-title'>
                        {S.getLocaleText("admin.userAdministration.userManipulationScreen.visualStyles.visualStyle")}
                    </div>
                </div>
                <div className='value'>
                    {visualstyle}
                </div>
                {this.renderCTAForStyleAndImageSelection(false, 3)}
            </div>
        );
    },

    renderProfileImageSection() { // for lxp essentials
        var isImageNeedToConvertToBase64 = this.state.userImage.startsWith("http");
        if (isImageNeedToConvertToBase64) {
            var me = this;
            FileSelectionHelper.urlToBase64(this.state.userImage, function (base64, fileType) {
                me.setProfileImage(base64);
            });
        }
        return <div className='v2-profile-img-section'>
            <div className='profile-img-details' >
                <div className={`profile-img ${this.state.userImage ? '' : 'no-avatar'}`}>
                    {<img src={this.state.userImage ? this.state.userImage :  "Images/profile/EmptyAvatar.png"}></img>}
                </div>
                <div className='profile-img-title'>{S.getLocaleText('admin.userAdministration.userManipulationScreen.v2ProfileImageTitle')}</div>
            </div>
            {this.renderCTAForStyleAndImageSelection(!this.state.userImage,2)}
        </div>
    },


    renderOnboardingOverlay: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls="lxp-onboarding-view">
                    <SkilltronUI.view.onboarding.EssentialsUserOnboarding
                        ctrCls={'pop-up-overlay'}
                        user={this.props.user}
                        userContext={2}
                        onUserImageOrStyleUpdate={this.props.handleUserImageOrStyleUpdation}
                        isFullScreen={false}
                        pageContext={this.state.onboardingPageContext}
                        onCloseOnboarding={() => {
                            this.setState({
                                onboardingPageContext : 0
                            })
                        }}
                        fromUserProfile={true}
                        showLoadingMask={false}
                        proceedToSaveUser={this.proceedToSaveUser}
                        >
                    </SkilltronUI.view.onboarding.EssentialsUserOnboarding>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    render: function () {
        let loadingState = this.state.loadingState;
        if (loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return this.showFetchingMessage()
        }

        const {
            showUserNameEditView,
            showPasswordEditView
        } = this.state;
        const { user, disallowProfileUpdate, isUserView } = this.props;
        let isCreation = this.props.isUserCreation;
        const disallowUserDefinedFieldsUpdate = isUserView && user.getSecuritySetting().disallowUserDefinedFieldsUpdate === true;
        const userDefinedFieldDisableUpdateCls = disallowUserDefinedFieldsUpdate ? " disabled-element " : "";
        const disallowUserFirstClassFieldsUpdate = isUserView && user.getSecuritySetting().disallowUserFirstClassFieldsUpdate === true;
        const firstClassFieldDisableUpdateCls = disallowUserFirstClassFieldsUpdate ? " disabled-element " : "";

        let disableUpdateCls = disallowProfileUpdate ? "disabled-element" : "";

        // Determining display status of Image Selector - to be hidden mobile/tablet
        let imageSelectorWithProfileInfo = "", imageSelectorCls = "hidden-xs hidden-sm",
            isMobile = (Heuristix.support.isTablet() && !Heuristix.support.os.ios) || Heuristix.support.isMobilePhone();
        if (isMobile) {
            imageSelectorCls += " hide";
        } else {
            const { CREATOR_ECONOMY } = Skilltron.model.CorporateWidgetKeys;
            const creatorEconomyAppName = LearnerLandingPageHelper.getWidgetTitle(user, CREATOR_ECONOMY);

            imageSelectorWithProfileInfo = (
                <div className={"half-width profile-pic-field " + disableUpdateCls}>
                    {(!user.isLxpEssentialsClient() || !this.props.fromProfile) && <div className="input-label-item">
                        {S.getLocaleText("admin.userAdministration.userManipulationScreen.profileImageTitle")}
                    </div>}
                    {user.isLxpEssentialsClient() && this.props.fromProfile ?
                       <div style={{ display : "flex", flexDirection : "column", gap : "20px"}}>
                        {this.renderVisualStyleSection()}
                        {this.renderProfileImageSection()}  
                       </div>
                    :  
                     <SkilltronUI.util.ImageSelectorAndCropper
                        label={S.getLocaleText("admin.userAdministration.userManipulationScreen.profilePictureLabel")}
                        defaultImageUrl={this.state.userImage}
                        allowedAspectRatio={1}
                        disabled={disallowProfileUpdate}
                        ctrCls={"input-item " + imageSelectorCls}
                        autoCropArea={1}
                        onReady={this.setProfileImage}
                        onSelectionCancelled={this.removeProfileImage}
                        onImageError={this.removeProfileImage}
                    />}
                    {user.isCreatorEconomyEnabled() && [
                        this.renderProfileHeadline(creatorEconomyAppName),
                        this.renderProfileDescription(creatorEconomyAppName),
                    ]}
                </div>
            );
        }

        let permissionsSection = "";
        let formCls = "col-xs-12 col-sm-offset-1 col-sm-10 col-lg-offset-2 col-lg-8 data-input-form user-profile-form admin";
        if (isUserView) {
            formCls += " user-view";
        } else {
            permissionsSection = (
                <div>
                    <div className="form-heading small-heading permission-heading">
                        {S.getLocaleText("admin.userAdministration.userManipulationScreen.permissionsForUserTitle")}
                        <span className="mandatory-field-info">
                            <AppIcon ctrCls="required-field-icon" iconCls="icon-required-field"/>
                            {S.getLocaleText("admin.userAdministration.userManipulationScreen.permissionMandatoryInfo")}
                        </span>
                    </div>
                    <div className="input-item permission-container">
                        <SkilltronUI.view.admin.UserPermissionSelection
                            key={this.state.adminRestrictionsData && this.state.adminRestrictionsData.key}
                            allContextsAndPermissions={this.state.allContextsAndPermissions}
                            user={user}
                            userToManipulate={this.state.userObject}
                            allListTypeUserDefinedFields={this.props.allListTypeUserDefinedFields}
                            adminRestrictionsData={this.state.adminRestrictionsData}
                            onContextUpdate={this.updateUserAdminContextData}
                            onSelectionChange={this.onContextChange}/>
                    </div>
                    <hr/>
                </div>);
        }

        const userLicenseUdfId = user.getUserLicenseUdfId();
        const additionalCssClassesForFields = [{fieldId: userLicenseUdfId, cssClassName: "hide-element"}];
        const isPrivacyControlEnabled = user.isPrivacyControlEnabled();

        return (
            <div className="user-profile-form-container app-form-container">
                {isPrivacyControlEnabled && this.renderPIIMessage()}
                <Scrollbars className={isPrivacyControlEnabled ? "add-user-container" : ""}>
                    <div className={formCls}>
                        {this.renderFormHeader()}
                        <div className="form-heading small-heading">
                            {S.getLocaleText("admin.userAdministration.userManipulationScreen.userInformationTitle")}
                        </div>
                        <div className="input-item">
                            {this.renderUserNameField()}
                            {this.renderPasswordField()}
                        </div>

                        <div className="input-item">
                            <SkilltronUI.util.RequiredField
                                ctrCls={"half-width firstname-field " + disableUpdateCls + firstClassFieldDisableUpdateCls}
                                labelItem={S.getLocaleText("admin.userAdministration.userManipulationScreen.firstNameLabel")}>
                                <input
                                    type="text"
                                    value={this.state.firstName}
                                    onChange={this.requestChange("firstName")}
                                    readOnly={disallowUserFirstClassFieldsUpdate}
                                    disabled={disallowUserFirstClassFieldsUpdate || disallowProfileUpdate}
                                    placeholder={S.getLocaleText("admin.userAdministration.userManipulationScreen.firstNamePlaceholder")}/>
                            </SkilltronUI.util.RequiredField>
                            <div
                                className={"half-width lastname-field " + disableUpdateCls + firstClassFieldDisableUpdateCls}>
                                <div className="input-label-item">
                                    {S.getLocaleText("admin.userAdministration.userManipulationScreen.lastNameLabel")}
                                </div>
                                <input
                                    className="input-item"
                                    type="text"
                                    value={this.state.lastName}
                                    readOnly={disallowUserFirstClassFieldsUpdate}
                                    onChange={this.requestChange("lastName")}
                                    disabled={disallowUserFirstClassFieldsUpdate || disallowProfileUpdate}
                                    placeholder={S.getLocaleText("admin.userAdministration.userManipulationScreen.lastNamePlaceholder")}/>
                            </div>
                        </div>

                        <div className="input-item">
                            <div className={"half-width email-field " + disableUpdateCls + firstClassFieldDisableUpdateCls}>
                                <div className="input-label-item">
                                    {S.getLocaleText("admin.userAdministration.userManipulationScreen.emailLabel")}
                                </div>
                                <input
                                    className="input-item"
                                    type="email"
                                    value={this.state.email}
                                    readOnly={disallowUserFirstClassFieldsUpdate}
                                    onChange={this.requestChange("email")}
                                    disabled={disallowUserFirstClassFieldsUpdate || disallowProfileUpdate}
                                    placeholder={S.getLocaleText("admin.userAdministration.userManipulationScreen.emailPlaceholder")}/>
                            </div>
                            <div
                                className={"half-width mobile-number-field " + disableUpdateCls + firstClassFieldDisableUpdateCls}>
                                <div className="input-label-item">
                                    {S.getLocaleText("admin.userAdministration.userManipulationScreen.mobileNumberLabel")}
                                </div>
                                <input
                                    className="input-item"
                                    type="text"
                                    value={this.state.mobileNumber}
                                    readOnly={disallowUserFirstClassFieldsUpdate}
                                    onChange={this.requestChange("mobileNumber")}
                                    disabled={disallowUserFirstClassFieldsUpdate || disallowProfileUpdate}
                                    placeholder={S.getLocaleText("admin.userAdministration.userManipulationScreen.mobileNumberPlaceholder")}/>
                            </div>
                        </div>
                        <div className="input-item">
                            {this.renderUserStatusDropDown()}
                            <UserLicenseField
                                user={user}
                                isUserCreation={this.props.isUserCreation}
                                userDefinedFields={this.state.userDefinedFields}
                                setUserDefinedFields={this.updateSelectedUdfValues}
                                userStatus = {this.state.userObject.userStatus}
                                isEditUser = {this.props.isEditUser}
                            />
                        </div>
                        <hr/>

                        {permissionsSection}

                        <div className="form-heading small-heading">
                            {S.getLocaleText("admin.userAdministration.userManipulationScreen.profileOtherInformationTitle")}
                        </div>
                        <div className="profile-info-and-image-upload">
                            {imageSelectorWithProfileInfo}
                            <SkilltronUI.util.ResumableJS
                                ref={"userImageUpload"}
                                onUploadError={this.showErrorMessage}
                                onUploadComplete={this.proceedToSaveUser}
                                contextType={Skilltron.model.FileProcessing.FileContextTypes.USER_PROFILE}
                            />
                            <div className="half-width">
                                <SkilltronUI.util.CascadingUserDefinedFieldsSelector
                                    allFieldsVisible={true}
                                    userDefinedFields={this.state.userDefinedFields}
                                    allowValuesMultiSelect={false}
                                    isSearchable={true}
                                    selectedFieldsAndValues={this.state.userDefinedFields}
                                    showMandatory={true}
                                    isDisabledEdit={disallowUserDefinedFieldsUpdate}
                                    user={user}
                                    ctrCls={"col-xs-12 no-padding input-item " + userDefinedFieldDisableUpdateCls}
                                    fieldCls={"col-xs-12 no-padding " + userDefinedFieldDisableUpdateCls}
                                    udfFieldCls={"col-xs-4 no-padding " + userDefinedFieldDisableUpdateCls}
                                    containerCls={"user-search-udf-filter "}
                                    additionalCssClassesForFields={additionalCssClassesForFields}
                                    onChange={this.updateSelectedUdfValues}
                                />
                            </div>
                        </div>
                        {!isCreation && this.renderManagerSection()}
                        {!isCreation && this.renderReporteeSection()}
                    </div>
                    {showUserNameEditView && this.renderUserNameEditView()}
                    {showPasswordEditView && this.renderPasswordEditView()}
                    {this.renderAdminRestrictionAlert()}
                    {this.renderButtons()}
                    {this.state.onboardingPageContext && this.renderOnboardingOverlay()}
                </Scrollbars>
            </div>);
    },

    isUserUpdatedToSuperAdmin: function(){
        var contexts = JSON.parse(this.state.userObject.contexts || '[]')
        var isSkillMaster = contexts.contains(Skilltron.app.AppHelper.UserContexts.SKILLMASTER),
            isAdmin = contexts.contains(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR),
            isSubadmin = this.state.adminRestrictionsDataMirror.udfValues.length > 0;
        var isExistingSuperAdmin = isSkillMaster && isAdmin && !isSubadmin;

        if(!isExistingSuperAdmin){
            var isNewAdmin = this.state.allContextsAndPermissions.find(function(contextType){
                return contextType.contextTypeId === 1
            }).checked;
            var isNewSkillmaster = this.state.allContextsAndPermissions.find(function(contextType){
                return contextType.contextTypeId === 3
            }).checked;
            return isNewAdmin && isNewSkillmaster && this.state.adminRestrictionsData.udfValues.length === 0;
        }
        return false;
    },

    resetCheckedPermissions: function (permissions) {
        return permissions.map(function (permission) {
            permission.checked = false;
            permission.permissions = permission.permissions.map(function (contextPermission) {
                contextPermission.checked = false;
                return contextPermission;
            });
            return permission;
        })
    },

    updateNewUserNameField: function (userNameValue) {
        this.setState({
            doesNewUserNameAlreadyExist: false,
            userName: userNameValue
        });
    },

    validateNewUserName: function () {
        if(!this.state.userName?.trim()){
            return;
        }

        var me = this;
        this.setState({
            userNameCheckInProgress: true
        });

        var userNameExistsCheck = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/doesUserNameAlreadyExist"),
            parameterString: JSON.stringify({
                stringParameter: this.state.userName.toLowerCase()
            }),
            callback: function (data) {
                var userNameAlreadyExists = JSON.parse(data);
                me.setState({
                    userNameCheckInProgress: false,
                    doesNewUserNameAlreadyExist: userNameAlreadyExists
                });
            }
        });
        userNameExistsCheck.submitRequest();
    },

    updateSelectedUdfValues: function (userDefinedFields) {
        this.trackUserStateUpdate("userDefinedFields",userDefinedFields);
        this.setState({
            userDefinedFields: userDefinedFields
        });
    },

    addManagerToUserObject: function (manager) {
        var userObject = this.state.userObject;
        userObject.managers.push(manager);
        this.trackUserStateUpdate("userObject",userObject);
        this.setState({
            userObject: userObject
        });
    },

    addReporteeToUserObject: function (reportee) {
        var userObject = this.state.userObject;
        userObject.reportees.push(reportee);
        this.trackUserStateUpdate("userObject",userObject);
        this.setState({
            userObject: userObject
        });
    },

    removeReporteeInUserObject: function (reportee) {
        var userObject = this.state.userObject;
        var existingReportee = userObject.reportees.find(function (reporteeObject) {
            return reporteeObject.userId === reportee.userId && reporteeObject.managerType === reportee.managerType;
        });
        if (existingReportee) {
            userObject.reportees.remove(existingReportee);
            this.trackUserStateUpdate("userObject",userObject);
            this.setState({
                userObject: userObject
            });
        }
    },

    removeManagerFromUserObject: function (manager) {
        var userObject = this.state.userObject;
        var existingManager = userObject.managers.find(function (managerObject) {
            return managerObject.userId === manager.userId && managerObject.managerType === manager.managerType;
        });
        if (existingManager) {
            userObject.managers.remove(existingManager);
            this.trackUserStateUpdate("userObject",userObject);
            this.setState({
                userObject: userObject
            });
        }
    },

    addMetaFieldsToUserObject: function (organizationMetaFields, userToManipulate) {
        var metaFields = organizationMetaFields.map(function (field) {
            return new Skilltron.model.UserDefinedField(Object.assign({}, field));
        }, this);

        if (!userToManipulate) {
            userToManipulate = new Skilltron.model.CorpUser();
            userToManipulate.setUserImage("");
            userToManipulate.organizationalMetaDataFields = metaFields;
        } else {
            userToManipulate.organizationalMetaDataFields.forEach(function (field) {
                var currentField = metaFields.find(function (orgField) {
                    return field.fieldId === orgField.fieldId;
                });
                if (currentField) {
                    field.allowedValues = currentField.allowedValues;
                    field.dependent = currentField.dependent;
                }
            }, this);
        }

        if (this.props.user.isRestrictedAdminUser()) {
            this.props.user.restrictedAdminConfiguration.forEach(function (fieldConfig) {
                var orgUdfField = userToManipulate.organizationalMetaDataFields.find(function (orgField) {
                    return orgField.fieldId === fieldConfig.fieldId;
                });
                orgUdfField.allowedValues = orgUdfField.allowedValues.filter(function (allowedValue) {
                    return fieldConfig.listItemIds.contains(allowedValue.listItemId);
                });
            });
        }
        return userToManipulate;
    },

    renderManagerSection: function () {
        var managerTypes = this.state.managerTypes;
        var managerAddItems = [];
        var managers = this.state.userObject.managers;

        managerTypes.forEach(function (managerType) {
            if (this.props.isUserView) {
                managers = this.state.userObject.managers.filter(function (manager) {
                    return manager.managerType === managerType.id;
                });
            }

            if (!this.props.isUserView || managers.length !== 0) {
                var managerItem = (<div key={managerType.id} className="manager-list">
                    <div className="input-label-item manager-type">
                        {managerType.name}
                    </div>
                    <SkilltronUI.view.admin.UserReporteeSelection key={managerType.id}
                                                                  reportees={managers} //Managers are passed as reportee to UserReporteeSelection
                                                                  onAddNewReportee={this.addManagerToUserObject}
                                                                  onRemoveReportee={this.removeManagerFromUserObject}
                                                                  editable={!this.props.isUserView && !this.props.disallowProfileUpdate}
                                                                  user={this.props.user}
                                                                  managerType={managerType.id}
                                                                  ctrCls={this.props.isUserView ? "user-profile-manager-info" : ""}
                                                                  currentUser={this.state.userObject}
                                                                  isManager={true}
                                                                  excludedUsers={this.state.userObject.reportees.map(function (user) {
                                                                      return user.userId;
                                                                  })}/>
                </div>);
                managerAddItems.push(managerItem);
            }
        }, this);

        return (
            <div className="manager-info-section">
                {/* If there are no managers and current view if User Profile, then no need to render this section */}
                {managers.length === 0 && this.props.isUserView ? null : (
                    <div>
                        <hr />
                        <div className="form-heading small-heading manager-info-heading">
                            {S.getLocaleText("admin.userAdministration.userManipulationScreen.managerInfo")}
                        </div>
                        {managerAddItems}
                    </div>
                )}

                {this.inActiveUserPresent() ? (
                    <div className="tooltip-info">
                        <AppIcon
                            iconCls={"exclamation-octagon"}
                            iconColor={"red"}
                        />
                        <div>{S.getLocaleText("admin.userAdministration.userManipulationScreen.inactiveUser")}</div>
                    </div>
                ) : null}
                <hr />
            </div>
        );
    },

    inActiveUserPresent: function () {
        var reportees = this.state.userObject.reportees;
        return reportees.some((reportee) => reportee.status === 2);
    },

    renderReporteeSection: function () {
        var managerTypes = this.state.managerTypes;
        var reporteeAddItems = [];
        var reportees = this.state.userObject.reportees;

        managerTypes.forEach(function (managerType) {
            if (this.props.isUserView) {
                reportees = this.state.userObject.reportees.filter(function (reportee) {
                    return reportee.managerType === managerType.id;
                });
            }
            if (!this.props.isUserView || reportees.length !== 0) {
                var reporteeItem = (<div key={managerType.id}>
                    <div className="form-heading small-heading">
                        {S.getLocaleText("admin.userAdministration.userManipulationScreen.reporteeUnderManagerTreeLabel").format(managerType.name)}
                    </div>
                    <SkilltronUI.view.admin.UserReporteeSelection key={managerType.id}
                                                                  reportees={reportees}
                                                                  onAddNewReportee={this.addReporteeToUserObject}
                                                                  onRemoveReportee={this.removeReporteeInUserObject}
                                                                  editable={!this.props.isUserView && !this.props.disallowProfileUpdate}
                                                                  user={this.props.user}
                                                                  managerType={managerType.id}
                                                                  ctrCls={this.props.isUserView ? "user-profile-manager-info" : ""}
                                                                  currentUser={this.state.userObject}
                                                                  excludedUsers={this.state.userObject.managers.map(function (user) {
                                                                      return user.userId;
                                                                  })}/>
                    <hr/>
                </div>);
                reporteeAddItems.push(reporteeItem);
            }
        }, this);

        return reporteeAddItems;
    },

    validatePassword: function () {
        var errorMessage = "";
        if (!this.isValidPassword()) {
            if (this.state.password === "") {
                errorMessage = S.getLocaleText("admin.userAdministration.userManipulationScreen.choosePasswordLabel");
            } else {
                errorMessage = S.getLocaleText("admin.userAdministration.userManipulationScreen.passwordNotMatchLabel");
            }
        }
        this.setState({
            passwordComplexityError: errorMessage
        });
    },

    isValidPassword: function () {
        var isCreation = this.props.isUserCreation;
        var passwordRegexString = this.props.user.getPasswordComplexityRegex();
        if (isCreation) {
            if (this.state.password.length > 0) {
                if (passwordRegexString !== "") {
                    var passwordRegex = new RegExp(passwordRegexString);
                    return passwordRegex.test(this.state.password);
                } else {
                    return true;
                }
            } else {
                return false;
            }
        } else {
            if (!this.props.user.isPasswordSalted()) {
                if (this.state.password.length > 0) {
                    if (passwordRegexString !== "") {
                        var passwordRegex = new RegExp(passwordRegexString);
                        return passwordRegex.test(this.state.password);
                    } else {
                        return true;
                    }
                } else {
                    return false;
                }
            } else {
                return true;
            }
        }
    },

    renderUserStatusDropDown: function () {
        var statusDropDown = "";
        var isNotCreation = !this.props.isUserCreation;
        if (!this.props.isUserView && isNotCreation) {
            statusDropDown = (
                <div className="half-width user-status-field ">
                    <div className="input-label-item">{S.getLocaleText("common.userStatus")}</div>
                    <SelectControl onChange={this.setUserStatus}
                                   clearable={false}
                                   searchable={false}
                                   value={this.state.userStatus}
                                   className={"user-status dropdown {0}".format(this.state.userStatus === Skilltron.model.User.UserStatus.INACTIVE ? 'disabled' : '')}
                                   options={Skilltron.model.User.getUserStatusOptions()}/>
                </div>);
        }
        return statusDropDown;
    },

    setUserStatus: function (selectedOption) {
        this.trackUserStateUpdate("userStatus",selectedOption.value);
        this.setState({
            userStatus: selectedOption.value
        });
    },

    showUserNameChangeView: function () {
        this.setState({
            showUserNameEditView: true
        });
    },

    showPasswordChangeView: function () {
        this.setState({
            showPasswordEditView: true
        });
    },

    hideUserNameChangeView: function () {
        this.setState({
            showUserNameEditView: false
        });
    },

    hidePasswordChangeView: function () {
        this.setState({
            showPasswordEditView: false
        });
    },

    changePassword: function (newPassword) {
        if (!this.props.user.isPasswordSalted()) {
            this.setState({
                password: newPassword,
                showPasswordEditView: false
            }, function () {
                this.state.userObject.setPassword(newPassword);
            });
        } else {
            this.setState({
                showPasswordEditView: false
            });
        }
    },
    changeUserName: function (newUserName) {
        this.setState({
            userName: newUserName,
            showUserNameEditView: false
        }, function () {
            this.state.userObject.setUserName(newUserName);
        })
    },
    onContextChange: function (newContextAndPermissions) {
        this.trackUserStateUpdate("allContextsAndPermissions",newContextAndPermissions)
        this.setState({
            allContextsAndPermissions: newContextAndPermissions
        });
    },

    selectProfilePdfFromLocalDisk: function (e, isPrivate) {
        var fileChangeMethod = (isPrivate == "true") ? this.proceedToUploadPrivateDocument : this.proceedToUploadProfilePDF;
        if (!this.state.profilePdfSelector) {
            var allowedFileType = ["pdf"];
            var profilePdfSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileType,
                onFileSelectChange: fileChangeMethod,
                onFileSelectionFailed: this.onFileSelectionFailed
            });
            this.setState({
                profilePdfSelector: profilePdfSelector
            }, function () {
                profilePdfSelector.openFileBrowser();
            });
        } else {
            this.state.profilePdfSelector.openFileBrowser();
        }
    },

    proceedToUploadProfilePDF: function () {
        this.refs.publicProfileUpload.addFile(this.state.profilePdfSelector.getFile());
        this.setState({
            profileUploadInProgress: true
        });

    },

    proceedToUploadPrivateDocument: function () {
        this.refs.privateProfileUpload.addFile(this.state.profilePdfSelector.getFile());
        this.setState({
            privateUploadInProgress: true
        });
    },
    setPublicProfileLinks: function (uploadedResult) {
        var publicProfile = {"url": uploadedResult.url, "consumableUrl": uploadedResult.consumableUrl};
        this.setState({
            profileUploadInProgress: false,
            profileLink: publicProfile,
            profilePdfSelector: null
        });
    },
    setPrivateProfileLinks: function (uploadedResult) {
        var privateDocument = {
            "url": uploadedResult.url,
            "consumableUrl": uploadedResult.consumableUrl
        };

        var privateDocuments = this.state.privateDocumentLinks;
        privateDocuments.push(privateDocument);
        this.setState({
            privateUploadInProgress: false,
            privateDocumentLinks: privateDocuments,
            profilePdfSelector: null
        });
    },
    showErrorMessage: function (response) {
        var errorMessage = (response.message) ? response.message : S.getLocaleText("common.genericErrorMessage");
        this.setState({
            profilePdfSelector: null
        }, function () {
            Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
        });
    },
    onFileSelectionFailed: function () {
        this.setState({
            profilePdfSelector: null
        }, function () {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("admin.userAdministration.userManipulationScreen.invalidProfileDocumentFile")
            });
        });
    },

    setProfileImage: function (imageDataUrl) {
        var isImageUpdated = false; 
        if(!this.state.userImage.startsWith('http')){
            isImageUpdated = true;
        }
        if(!isImageUpdated){
            this.initialStateAfterRender['userImage'] = imageDataUrl
        }
        this.trackUserStateUpdate("userImage",imageDataUrl);
        this.setState({
            userImage: imageDataUrl,
            isUserProfileImageUpdated:isImageUpdated
        });
    },

    removeProfileImage: function () {
        this.setProfileImage("");
    },

    removeProfileLink: function (fileUrl) {
        this.setState({
            profileLink: null
        });
    },

    removePrivateDocument: function (consumableLink) {
        var privateDocuments = this.state.privateDocumentLinks;
        var removedDocument = privateDocuments.findAndRemove(function (document) {
            return document.consumableUrl == consumableLink;
        });
        if (removedDocument) {
            this.setState({
                privateDocuments: privateDocuments
            });
        }
    },

    showProfilePdf: function (fileToView) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls="live-class-alert-overlay contact-us-section">
                    <AppButton buttonCls="close-alert-button floating-action-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={function () {
                                   Skilltron.app.AppHelper.hideUserAlert();
                               }}/>
                    <div className="user-alert full-height">
                        <iframe className={"embedded-iframe"} src={fileToView}
                                allowfullscreen/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    hideProfilePreview: function () {
        this.setState({
            viewState: 1
        });
    },

    canSaveUser: function () {
        var mandatoryFieldsFilled = true;
        if (this.state.userObject) {
            this.state.userObject.organizationalMetaDataFields.forEach(function (metaDataField) {
                if (metaDataField.isMandatory) {
                    var metaFieldValues = this.state.userDefinedFields;
                    var metaFieldSelectedValue = metaFieldValues.find(function (value) {
                        return value.fieldId === metaDataField.fieldId;
                    });
                    if (metaFieldSelectedValue) {
                        var nonNullValues = metaFieldSelectedValue.fieldValues.filter(function (selectedValue) {
                            return typeof selectedValue !== "undefined" && selectedValue !== null && selectedValue !== "";
                        });
                        if (nonNullValues.length === 0) {
                            mandatoryFieldsFilled = false;
                        }
                    }
                }
            }, this);
        }

        var isCreation = this.props.isUserCreation,
        selectedPermissions = this.props.fromProfile ? this.getContextAndPermissionsFromUserData() : this.getContextAndPermissionsForSave(),
            isUserNameValid = this.state.userName.length > 0 && (!isCreation ||
                (!this.state.doesNewUserNameAlreadyExist && !this.state.userNameCheckInProgress));
        var isPasswordValid = this.isValidPassword();
        var isValidImageUrl = !this.state.userImage.startsWith("http");
        return isUserNameValid && isPasswordValid && mandatoryFieldsFilled && this.state.firstName.length > 0 && selectedPermissions.allowedContexts !== '[]' && isValidImageUrl && this.hasUserDataChanged();
    },

    showAdminRestrictionAlert: function () {
        if (JSON.stringify(this.state.adminRestrictionsData) !== JSON.stringify(this.state.adminRestrictionsDataMirror)) {
            this.setState({
                displayAdminRestrictionAlert: true
            });
        } else {
            this.saveUser();
        }
    },

    hideAdminRestrictionAlert: function () {
        this.setState({
            displayAdminRestrictionAlert: false
        });
    },

    renderAdminRestrictionAlert: function () {
        var overLayToRender = "";
        if (this.state.displayAdminRestrictionAlert) {
            var me = this;
            overLayToRender = <SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()}
                                                                 ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"assignment-confirmation"}
                                                                 messageText={S.getLocaleText("admin.userAdministration.userManipulationScreen.subAdminChangeAlert")}
                                                                 noButtonText={S.getLocaleText("common.cancelButton")}
                                                                 yesButtonText={S.getLocaleText("common.proceed")}
                                                                 onCancel={this.hideAdminRestrictionAlert}
                                                                 onSubmit={this.checkAndPromptAlertForSkillAddition}/>
            </SkilltronUI.util.LocalizedOverlay>;
        }
        return overLayToRender;
    },

    saveUser: function () {
        var maskingText = this.state.userObject && !this.state.userObject.userId ? S.getLocaleText("admin.userAdministration.userManipulationScreen.createUserInProgress") :
            S.getLocaleText("admin.userAdministration.userManipulationScreen.updateUserInProgress").format(this.state.userObject.userName);
        this.hideAdminRestrictionAlert();
        Skilltron.app.AppHelper.showLoadingMask({text: maskingText});
        if (this.state.userImage) {
            var fileObj = Skilltron.app.SimpleFileHelper.convertDataURLToFile(this.state.userImage);
            this.refs.userImageUpload.addFile(fileObj);
        } else {
            this.proceedToSaveUser();
        }
    },

    isSuperAdminWithTrainerCreation: function () {
        var contextsAndPermissionsData = this.getContextAndPermissionsForSave();
        var adminRestrictionsData = this.state.adminRestrictionsData;
        return (typeof adminRestrictionsData.udfValues === "undefined" || adminRestrictionsData.udfValues.length === 0) && (contextsAndPermissionsData.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.SKILLMASTER)
            && contextsAndPermissionsData.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR));
    },

    checkAndPromptAlertForSkillAddition: function () {
        if (this.isSuperAdminWithTrainerCreation()) {
            var me = this;
            var approvalMessage = S.getLocaleText("admin.userAdministration.userManipulationScreen.skillAdditionConfirmation").format("{0} {1}".format(this.state.firstName, this.state.lastName));
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                            messageText={approvalMessage}
                            onSubmit={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                                me.addInAllSkills = true;
                                me.canUpdateSkillMapping = true;
                                Skilltron.app.AppHelper.showUserAlert({
                                    messageText: S.getLocaleText("admin.userAdministration.userManipulationScreen.skillAdditionBgMessage"),
                                    okButtonClickHandler: function () {
                                        me.saveUser();
                                    }
                                });
                            }} onCancel={function () {
                                me.canUpdateSkillMapping = true;
                                Skilltron.app.AppHelper.hideUserAlert();
                                me.saveUser();
                        }} ctrCls={"enrollment-popup-alert"}/>
                    </SkilltronUI.util.LocalizedOverlay>)
            });
        } else {
            this.saveUser();
        }
    },

    proceedToSaveUser: function (uploadedResult, navigateToHome = true) {
        var userImage = "";
        if (uploadedResult) {
            userImage = uploadedResult.url;
        }


        var me = this, contextsAndPermissionsData = this.getContextAndPermissionsForSave();
        var privateDocuments = [];
        this.state.privateDocumentLinks.forEach(function (privatePath) {
            privateDocuments.push(privatePath);
        });

        var userProfileUrlDocument = {
            "privateDocumentLinks": privateDocuments,
            "profileDocumentLink": this.state.profileLink
        };

        var userDefinedFields = JSON.parse(JSON.stringify(this.state.userDefinedFields)); // Avoid userDefinedFields state mutation
        var userDefinedFieldsToSave = userDefinedFields.map(function (field) {
            field.allowedValues = [];
            field.values = [];
            return field;
        });

        var dataToSave = {
            userId: this.state.userObject.userId || 0,
            userName: this.state.userName,
            firstName: this.state.firstName,
            lastName: this.state.lastName,
            password: this.state.password,
            email: this.state.email,
            mobileNumber: this.state.mobileNumber,
            profileHeadline: this.state.profileHeadline,
            profileDescription: this.state.profileDescription,
            userStatus: this.state.userStatus,
            userImage: userImage,
            roleName: this.state.roleName,
            organizationalMetaDataFields: userDefinedFieldsToSave,
            contexts: me.props.fromProfile ? this.state.userObject.contexts : contextsAndPermissionsData.allowedContexts,
            productPermissions: contextsAndPermissionsData.productPermissions,
            userProfileUrlInfo: userProfileUrlDocument,
            userFullName: "{0} {1}".format(this.state.firstName, this.state.lastName),
            userEmail: this.state.email
        };
        dataToSave.organizationalMetaDataFields.forEach(function (metaDataField) {
            metaDataField.fieldValue = metaDataField.fieldValues[0];
        }, this);

        dataToSave.managers = [].concat(this.state.userObject.managers);
        dataToSave.reportees = [].concat(this.state.userObject.reportees);
        var adminRestrictionsData = structuredClone(this.state.adminRestrictionsData);
        adminRestrictionsData.userId = dataToSave.userId;
        dataToSave.adminRestrictionsData = adminRestrictionsData.udfValues;
        var isCreation = this.props.isUserCreation;
        let toIncludeSensitiveFields = this.props.user.productPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS);
        var saveUserOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/saveUser?addAdminToAllSkills={0}&canUpdateSkillMapping={1}&toIncludeSensitiveFields={2}".format(this.addInAllSkills, this.canUpdateSkillMapping, toIncludeSensitiveFields)),
            parameterString: JSON.stringify(dataToSave),
            suppressEvents: true, // In order to explicitly handle any error from server-side operation
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.addInAllSkills = false;
                me.canUpdateSkillMapping = false;
                var updatedUserInfo = JSON.parse(data);
                if (isCreation) {
                    dataToSave.userId = updatedUserInfo.userId;
                }
                dataToSave.userImage = (updatedUserInfo.userImage) ? updatedUserInfo.userImage : ""; // Setting userImage to updatedProfileImage which is a file url
                dataToSave.allowedContexts = JSON.parse(dataToSave.contexts);
                dataToSave.firstName = updatedUserInfo.firstName;
                dataToSave.lastName = updatedUserInfo.lastName;
               if(updatedUserInfo?.userLicenseValue === "No_License_Assigned"){
                let toastText = isCreation? 
                        S.getLocaleText("admin.userAdministration.userManipulationScreen.noLicenseAssignedMessageForCreateUser") : 
                        S.getLocaleText("admin.userAdministration.userManipulationScreen.noLicenseAssignedMessageForUpdateUser");
                Skilltron.app.AppHelper.showToast({
                            toastText: toastText,
                            toastType: Toast.Type.WARNING
                        });
                }
                me.setState({
                viewState: navigateToHome ? 2 : 1,
                saveCompletionResult: {isCreation: isCreation, updatedUser: dataToSave}
                }, function () {
                    if(navigateToHome){
                        me.props.onDone(isCreation, dataToSave);
                    }
                });
                if(!navigateToHome){
                    me.setState({
                        userImage : ''
                    })
                }
            }
        });
        saveUserOperation.submitRequest({
            scope: this,
            errorHandler: function (status, statusText, responseText) {
                var result = JSON.parse(responseText);
                var messagetoShow = result.exceptionMessage != null ? result.exceptionMessage : result.message;
                if(result?.errorCode ){
                    messagetoShow = getErrorMessage(result.errorCode) ?? messagetoShow;
                }
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: messagetoShow
                })
            }
        });
    },

    getContextAndPermissionsFromUserData: function () {
        var me = this;
        var allPermissionContext = me.state.allContextsAndPermissions;
        if (me.state.userObject.productPermissions) {
            var userPermissions = me.state.userObject.productPermissions.map(function (userPermission) {
                return userPermission.permissionId;
            });
            allPermissionContext.forEach(function (context) {
                var contextForPermission = context.permissions.map(x =>x.permissionId)
                context.checked = contextForPermission.some((x) => userPermissions.includes(x));
                context.permissions.forEach(function (permission) {
                    permission.checked = userPermissions.contains(permission.permissionId);
                });
            });
        }
        return allPermissionContext;
    },

    getContextAndPermissionsForSave: function () {
        var allContextsAndPermissions = this.state.allContextsAndPermissions;
        var data = {}, allowedContexts = [];
        data.productPermissions = [];
        allContextsAndPermissions.forEach(function (context) {
            if (context.checked) {
                allowedContexts.push(context.contextTypeId);
                context.permissions.forEach(function (permission) {
                    if (permission.checked) {
                        data.productPermissions.push({permissionId: permission.permissionId});
                    }
                });
            }
        });
        data.allowedContexts = JSON.stringify(allowedContexts);
        return data;
    },

    signalSaveCompletion: function () {
        var result = this.state.saveCompletionResult;
        this.props.onDone(result.isCreation, result.updatedUser);
    },

    renderPrivateDocumentSection: function () {
        var disallowUserFirstClassFieldsUpdate = this.props.isUserView && this.props.user.getSecuritySetting().disallowUserFirstClassFieldsUpdate === true;
        var documentRows = [], privateDocuments = this.state.privateDocumentLinks;
        if (privateDocuments.length > 0) { // Add all privateDocuments first
            privateDocuments.forEach(function (privateDocument, index) {
                documentRows.push(
                    <SkilltronUI.view.admin.ProfileDocDisplay
                        key={index}
                        onDeleteDocument={this.removePrivateDocument}
                        onViewDocument={this.showProfilePdf}
                        fileUrl={privateDocument.url}
                        consumableLink={privateDocument.consumableUrl}
                        canDelete={!disallowUserFirstClassFieldsUpdate}
                    />
                );
            }, this);
        }

        var privateProfileButton = "";
        if (this.state.privateUploadInProgress) {
            documentRows.push(<div key="private-doc-spinner" className="loading-spinner"/>);
        } else if (!disallowUserFirstClassFieldsUpdate) {
            var documentBtnLabel = privateDocuments.length > 0
                                    ? S.getLocaleText("admin.userAdministration.userManipulationScreen.addAnotherDocument")
                                    : S.getLocaleText("admin.userAdministration.userManipulationScreen.addFirstDocument");
            privateProfileButton = (
                <AppButton
                    key={privateDocuments.length + 1}
                    buttonLabel={documentBtnLabel}
                    buttonData="true"
                    buttonIconCls="icon-local-disk"
                    clickHandler={this.selectProfilePdfFromLocalDisk}
                />
            );
            documentRows.push(privateProfileButton);
            documentRows.push(
                <SkilltronUI.util.ResumableJS
                    key={"private-doc-upload"}
                    ref={"privateProfileUpload"} //We are using this Ref in mixin(RequestChangeMixin) to update the state value
                    onUploadError={this.showErrorMessage}
                    onUploadComplete={this.setPrivateProfileLinks}
                    contextType={Skilltron.model.FileProcessing.FileContextTypes.USER_PROFILE_DOC}
                ></SkilltronUI.util.ResumableJS>
            );
        }
        return documentRows;
    },

    updateUserAdminContextData: function (newContextData) {
        this.trackUserStateUpdate("adminRestrictionsData",newContextData)
        this.setState({
            adminRestrictionsData: newContextData
        });
    },

    onUserIdGenerateButtonClick(){
        this.setState({
            userNameCheckInProgress: true
        });
        const { firstName, lastName } = this.state;
        const request = {
            firstName,
            lastName
        };
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl("v1/api/users/generate-username"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            parameterString: JSON.stringify(request),
            callback:(response) => {
                this.setState({
                    userName: JSON.parse(response),
                    userNameCheckInProgress: false,
                    userNameKey: new Date().valueOf(),
                    doesNewUserNameAlreadyExist: false
                })
            }
        }).submitRequest({
            errorHandler: () => {
                this.setState({
                    userName: '',
                    userNameCheckInProgress: false,
                    userNameKey: new Date().valueOf(),
                    doesNewUserNameAlreadyExist: false
                })
            }
        });
    },
    
    renderImpersonateConfirmationPopup: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={this.getImpersonateConfirmationMsg()}
                        yesButtonText={"common.proceed"}
                        noButtonText={"common.cancelButton"}
                        displayNoButton={true}
                        onCancel={Skilltron.app.AppHelper.hideUserAlert}
                        onSubmit={this.impersonateUser}
                        ctrCls={"impersonate-confirmation-alert"}>
                    </SkilltronUI.util.CorporateUserConfirmationAlert>
                </SkilltronUI.util.LocalizedOverlay>
            )
        })        
    },

    getImpersonateConfirmationMsg(){
        let header = S.getLocaleText('impersonate.messageHeader');
        let userFullName = `${this.state.firstName} ${this.state.lastName}`?.trim()
        let messageText = S.getLocaleText('impersonate.popUpMessage').format(`<b>"${userFullName}"</b>`)
        let confirmationMsg1 = S.getLocaleText('impersonate.confirmationMessage1').format(`<b>${this.state.email}</b>`)
        let confirmationMsg2 = S.getLocaleText('impersonate.confirmationMessage2').format(`<b>"${userFullName}"</b>`)
        let confirmationMsg3 = S.getLocaleText('impersonate.confirmationMessage3') 
        return(
            <div className='impersonate-list-container'>
                <div className='header'>
                    {header}
                </div>
                <div className='impersonate-message' dangerouslySetInnerHTML={{__html:messageText}}>            
                </div>
                
                <div className='impersonate-list'>
                    <div className='impersonate-confirmation-msg'><span className='bullet-point'></span><span dangerouslySetInnerHTML={{__html:confirmationMsg1}}></span></div>
                    <div className='impersonate-confirmation-msg'><span className='bullet-point' ></span><span dangerouslySetInnerHTML={{__html:confirmationMsg2}}></span></div>
                    <div className='impersonate-confirmation-msg'><span className='bullet-point' ></span>{confirmationMsg3}</div>
                </div>
                <div className='impersonate-message2'>{S.getLocaleText('impersonate.proceedConfirmation')}</div>
            </div>
        )
    }
});
