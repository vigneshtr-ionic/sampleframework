/**
 * Created by ragu on 23-05-2017.
 */
import InfoIconTooltip from "../../../components/InfoIconTooltip";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserPermissionSelection = React.createClass({
    propTypes: {
        allContextsAndPermissions: React.PropTypes.array.isRequired,
        includeButtons: React.PropTypes.bool,
        onSelectionChange: React.PropTypes.func,
        onSelected: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        onBack: React.PropTypes.func,
        onContextUpdate: React.PropTypes.func,
        adminRestrictionsData: React.PropTypes.object,
        user: React.PropTypes.object,
        allListTypeUserDefinedFields: React.PropTypes.array,
        userToManipulate: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            allContextsAndPermissions: [],
            onSelectionChange: Utils.emptyFn,
            onSelected: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onBack: Utils.emptyFn,
            onContextUpdate: Utils.emptyFn,
            includeButtons: false,
            adminRestrictionsData: {},
            allListTypeUserDefinedFields: null,
            userToManipulate: {}
        };
    },

    getInitialState: function () {
        return {
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            allContextsAndPermissions: this.props.allContextsAndPermissions,
            showAdminSettings: this.isAdminContextIsChecked(this.props.allContextsAndPermissions),
            showContextPreferences: (this.props.adminRestrictionsData.udfValues && this.props.adminRestrictionsData.udfValues.length > 0),
            userDefinedFields: [],
            adminRestrictionsData: this.props.adminRestrictionsData || {},
            restrictionSelectionData: [],
            restrictionType: (this.props.adminRestrictionsData.udfValues && this.props.adminRestrictionsData.udfValues.length > 0)
                                ? SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUB_ADMIN : SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUPER_ADMIN
        };
    },

    componentDidMount: function () {
        if (this.props.allContextsAndPermissions.length > 0) {
            this.handleContextPermission(this.mapPermissionWithUserContext());
            this.handleUserManagementScopeDefaultPermission();
        } else {
            var me = this;
            Skilltron.app.StaticDataHelper.getProductPermissions().then(function (productPermissions) {
                me.handleContextPermission(productPermissions)
            });
        }
    },

    handleUserManagementScopeDefaultPermission: function()
    {
        let userInfo = this.props.userToManipulate;
        let allPermissionContext = this.props.allContextsAndPermissions;
        const productPermissions = Skilltron.model.User.ProductPermissions;
        if(userInfo) {
            let adminPermissions = allPermissionContext.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
            let addNewUserPermission = adminPermissions.find(x => x.permissionId === productPermissions.ADD_NEW_USERS);
            let editUserPermission = adminPermissions.find(x => x.permissionId === productPermissions.EDIT_USERS);
            let provideAdminAccessPermission = adminPermissions.find(x => x.permissionId === productPermissions.ADMIN_ACCESS);
            let provideTrainerAccessPermission = adminPermissions.find(x => x.permissionId === productPermissions.TRAINER_ACCESS);
            let provideLearnerAccessPermission = adminPermissions.find(x => x.permissionId === productPermissions.LEARNER_ACCESS);

            if(addNewUserPermission.checked || editUserPermission.checked) {
                if(!provideAdminAccessPermission.checked && !provideTrainerAccessPermission.checked && !provideLearnerAccessPermission.checked){
                    adminPermissions?.forEach(function(permission) {
                        if (permission.permissionId == productPermissions.ADMIN_ACCESS ||
                            permission.permissionId == productPermissions.TRAINER_ACCESS ||
                            permission.permissionId == productPermissions.LEARNER_ACCESS )
                        {
                            permission.checked = true;
                        }
                    }, this);
                }
            }
        }
        this.setState({
            allContextsAndPermissions: allPermissionContext
        });
    },

    render: function () {
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return this.showFetchingMessage()
        }
        return this.renderRoleAndPermissionForUser();
    },

    getOtherJourneyProductPermissions: function(){
        var ProductPermissions = Skilltron.model.User.ProductPermissions;
        return [ProductPermissions.CONFIG_AND_SEQUENCE_OTHER_JOURNEYS,
                ProductPermissions.MANAGE_LEARNERS_IN_OTHER_JOURNEYS,
                ProductPermissions.ANALYTICS_OF_OTHER_JOURNEYS,
                ProductPermissions.DELETE_OTHER_JOURNEYS];
    },
    getOtherAIContentProductPermissions: function(){
        var ProductPermissions = Skilltron.model.User.ProductPermissions;
        return [ProductPermissions.VIEW_EDIT_AI_CONTENT_CREATED_BY_OTHERS]
    },
    getPermissionsToIgnore: function(){
        const productPermissions = Skilltron.model.User.ProductPermissions;
        return [productPermissions.CREATE_AI_CONTENT];
    },
    getAdminManageUserPermissions: function(){
        const productPermissions = Skilltron.model.User.ProductPermissions;
        return[productPermissions.ADD_NEW_USERS,
               productPermissions.EDIT_USERS,
               productPermissions.DELETE_USERS,
               productPermissions.VIEW_USERS];
    },

    getOtherAdminPermissions: function(){
        const productPermissions = Skilltron.model.User.ProductPermissions;
        return[productPermissions.MANAGE_USER_DEVICES,
               productPermissions.MANAGE_TEAMS];
    },

    getUserManagementScopes: function() {
        const productPermissions = Skilltron.model.User.ProductPermissions;
        return [
            productPermissions.ADMIN_ACCESS,
            productPermissions.TRAINER_ACCESS,
            productPermissions.LEARNER_ACCESS
        ];
    },

    getUserDefinedFieldsSubPermissions: function() {
        const productionPermissions = Skilltron.model.User.ProductPermissions;
        return [
            productionPermissions.MANAGE_SENSITIVE_FIELDS
        ]
    },

    checkIsPermissionDisabled: function(permissionId){
        var ProductPermissions = Skilltron.model.User.ProductPermissions;
        if((permissionId === ProductPermissions.CONFIG_AND_SEQUENCE_OTHER_JOURNEYS
            || permissionId === ProductPermissions.DELETE_OTHER_JOURNEYS)
            && this.isAdminContextIsChecked(this.props.allContextsAndPermissions)
            && this.state.restrictionType === SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUB_ADMIN){
                return true;
        }
        return false;
    },

    getPermissionName: function(permission){
        var ProductPermissions = Skilltron.model.User.ProductPermissions
        switch(permission.permissionId){
            case ProductPermissions.ADDING_SKILLS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.addSkill");
            case ProductPermissions.APP_ADMINISTRATION:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.admin");
            case ProductPermissions.ADDING_PROGRAMS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.addProgram");
            case ProductPermissions.CREATE_JOURNEY:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.createStandardJourney");
            case ProductPermissions.CONFIG_AND_SEQUENCE_OTHER_JOURNEYS:
                if(this.props.user.isJourneyScoreCardEnabled()){
                    return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.configSequenceAndScorecard")
                }
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.configAndSequence");
            case ProductPermissions.MANAGE_LEARNERS_IN_OTHER_JOURNEYS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.manageLearner");
            case ProductPermissions.ANALYTICS_OF_OTHER_JOURNEYS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.analytics");
            case ProductPermissions.DELETE_OTHER_JOURNEYS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.delete");
            case ProductPermissions.CREATE_AI_CONTENT:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.createAIContent");
            case ProductPermissions.VIEW_EDIT_AI_CONTENT_CREATED_BY_OTHERS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.viewAndEditAIContentCreatedByOthers");
            case ProductPermissions.ADD_NEW_USERS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.addNewUsers");
            case ProductPermissions.EDIT_USERS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.editUsers");
            case ProductPermissions.DELETE_USERS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.deleteUsers");
            case ProductPermissions.VIEW_USERS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.viewUsers");
            case ProductPermissions.MANAGE_USER_DEFINED_FIELDS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.manageUserDefinedFields");
            case ProductPermissions.MANAGE_USER_DEVICES:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.manageUserDevices");
            case ProductPermissions.MANAGE_TEAMS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.manageTeams");
            case ProductPermissions.ADMIN_ACCESS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.adminAccess");
            case ProductPermissions.TRAINER_ACCESS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.trainerAccess");
            case ProductPermissions.LEARNER_ACCESS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.learnerAccess");
            case ProductPermissions.MANAGE_SENSITIVE_FIELDS:
                return S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.manageSensitiveFields");
            default:
                return Skilltron.app.TerminologyHelper.curateTerms(permission.permissionName)
        }
    },

    getEachPermissionForSkillMaster: function(permission, isOtherJourneyPermission, isPermissionRestricted){
        const isJourneyPermission = this.getOtherJourneyProductPermissions().contains(permission.permissionId);
        let isViewOrEditPermission = Skilltron.model.User.ProductPermissions.VIEW_EDIT_AI_CONTENT_CREATED_BY_OTHERS === permission.permissionId;
        let parentAIPermissionEnabled = false;
        if(isViewOrEditPermission){
                var skillmasterPermissions = this.state.allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.SKILLMASTER).permissions;
                parentAIPermissionEnabled = !!(skillmasterPermissions?.find(function(permission){
                    return permission.permissionId === Skilltron.model.User.ProductPermissions.CREATE_AI_CONTENT && permission.checked;
            },this))
        }

        let isDisabled = !isJourneyPermission ? isViewOrEditPermission && !parentAIPermissionEnabled : isPermissionRestricted && this.checkIsPermissionDisabled(permission.permissionId);

        return <div className={"skillmaster-permission-type {0}".format(isOtherJourneyPermission? "other-journeys-permission" : "")} key={permission.permissionId}>
                    <div className={"permission-type-select {0}".format(isJourneyPermission && this.checkIsPermissionDisabled(permission.permissionId) ? "disabled" : "")}
                        data-context={Skilltron.app.AppHelper.UserContexts.SKILLMASTER}
                        data-permission={permission.permissionId}
                        onClick={isPermissionRestricted || isDisabled ? Utils.emptyFn : this.changePermissionSelection}>
                        <SkilltronUI.util.Checkbox cls="enabled-status" checked={permission.checked} disabled={isDisabled}/>
                        <div className="share-preference-description">
                            {this.getPermissionName(permission)}
                        </div>
                    </div>
                </div>
    },

    getPermissionCheckbox: function(permission, permissionType, disableButton = false, callbackFn = Utils.emptyFn) {
        return (
            <div 
                className={permissionType} 
                onClick={disableButton ? Utils.emptyFn : (event) => callbackFn(event, permission)}
                data-permission={permission.permissionId}
            >
                <SkilltronUI.util.Checkbox cls="enabled-status" checked={permission.checked} disabled={disableButton}/>
                <div>
                    {this.getPermissionName(permission)}
                </div>
            </div>
        );
    },
    

    getUserManagementScopeCheckbox: function(permission, permissionType){

        return (
            <div className={permissionType} onClick={(event)=>this.enablePermissionForManageUser(event,permission)} data-permission={permission.permissionId}>
                <SkilltronUI.util.Checkbox cls="enabled-status" checked={permission.checked} disabled={false}/>
                <div>
                    {this.getPermissionName(permission)}
                </div>
            </div>
        )
    },

    enablePermissionForManageUser: function(event,permission){
        const productPermissions = Skilltron.model.User.ProductPermissions;
        let addOrEditUserPermission = [productPermissions.ADD_NEW_USERS,
            productPermissions.EDIT_USERS];
        let userManagementScopePermissions = this.getUserManagementScopes();
        if(permission.permissionId != productPermissions.VIEW_USERS || !this.isAnyManageUserPermissionEnabled()){
            this.changePermissionSelection(event);
        }
        if(permission.checked && this.getAdminManageUserPermissions().contains(permission.permissionId)){
            const allContextsAndPermissions = this.state.allContextsAndPermissions;
            const adminPermissions = allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
            let viewUserPermission = adminPermissions.find(x=>x.permissionId == productPermissions.VIEW_USERS);
            viewUserPermission.checked = true;
            let checkAnyUserManageScopePermissionChecked = adminPermissions?.some(permission => userManagementScopePermissions.contains(permission.permissionId) && permission.checked);
            if(addOrEditUserPermission.contains(permission.permissionId)){
                adminPermissions?.forEach(function(permission){
                    if(!checkAnyUserManageScopePermissionChecked && (userManagementScopePermissions.contains(permission.permissionId))){
                        permission.checked = true;
                    }
                }, this);
            }
            this.updateSelections(allContextsAndPermissions);
        }
        if(!permission.checked)
        {
            let allContextsAndPermissions = this.state.allContextsAndPermissions;
            let adminPermissions = allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
            if(addOrEditUserPermission.contains(permission.permissionId))
            {
                let otherUserManagePermissionId = addOrEditUserPermission.find(x => x !== permission.permissionId);
                let otherUserManagePermission = adminPermissions.find(x => x.permissionId === otherUserManagePermissionId);
                if(!otherUserManagePermission.checked)
                {
                    adminPermissions?.forEach(function(permission) {
                        if(permission.permissionId == productPermissions.ADMIN_ACCESS ||
                            permission.permissionId == productPermissions.TRAINER_ACCESS ||
                            permission.permissionId == productPermissions.LEARNER_ACCESS
                        ){
                            permission.checked = false;
                        }
                    }, this);
                    this.updateSelections(allContextsAndPermissions);
                }
            }
            else if(userManagementScopePermissions.contains(permission.permissionId))
            {
                let otherUserManagePermission = adminPermissions.filter(x => userManagementScopePermissions.contains(x.permissionId) && x.permissionId != permission.permissionId);
                let allUnchecked = otherUserManagePermission.every(x => x.checked == false);
                if(allUnchecked) {
                    permission.checked = true
                }
                this.updateSelections(allContextsAndPermissions);
            }
        }
    },

    renderPermissionForSkillMaster: function(permissions, isPermissionRestricted){
        var productPermissionsForSkillMaster = [], otherJourneysPermission=[], otherAiContentPermission=[];

        permissions.forEach(function(permission){
            if(this.getOtherJourneyProductPermissions().contains(permission.permissionId)){
                otherJourneysPermission.push(this.getEachPermissionForSkillMaster(permission, false, isPermissionRestricted), true)
            }
            else if(this.getOtherAIContentProductPermissions().contains(permission.permissionId)){
                otherAiContentPermission.push(this.getEachPermissionForSkillMaster(permission, false, isPermissionRestricted), true)
            }
            else if(!this.getPermissionsToIgnore().contains(permission.permissionId)){
                productPermissionsForSkillMaster.push(this.getEachPermissionForSkillMaster(permission, false, isPermissionRestricted), false)
            }

        },this);

        return <div className={"skillmaster-permission"}>
                    {productPermissionsForSkillMaster}
                    <div className={"other-journeys-permission"}>
                        <div className="other-journeys-permission-heading">
                            <div className="permission-heading" onClick={!isPermissionRestricted ? this.enableAllOtherJourney: Utils.emptyFn}>
                                <SkilltronUI.util.Checkbox cls="enabled-status" checked={this.isAllJourneyPermissionEnabled()} disabled={isPermissionRestricted}/>
                                <div className="heading-text">
                                    {S.getLocaleText("admin.userAdministration.userManipulationScreen.otherJourneyPermissionHeading")}
                                </div>
                            </div>
                        </div>
                        <div className="permission-types">
                            {otherJourneysPermission}
                        </div>
                    </div>
                    {this.props.user.getPlatformModuleConfiguration().isContentAuthoringEnabled() && <div className={"other-journeys-permission"}>
                        <div className="other-journeys-permission-heading">
                            <div className="permission-heading" onClick={!isPermissionRestricted ? this.enableAllOtherAIContent: Utils.emptyFn}>
                                <SkilltronUI.util.Checkbox cls="enabled-status" checked={this.isCreateAIContentPermissionEnabled()} disabled={isPermissionRestricted}/>
                                <div className="heading-text">
                                    {S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.createAIContent")}
                                </div>
                            </div>
                        </div>
                        <div className="permission-types">
                            {otherAiContentPermission}
                        </div>
                    </div>}
                </div>
    },

    renderViewBilling: function (adminType, isPermissionRestricted) {
        var permissions = this.props.allContextsAndPermissions;
        const viewBillingState = permissions.find(p => p.contextTypeId == Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR)?.permissions.find(p => p.permissionId == Skilltron.model.User.ProductPermissions.VIEW_BILLING)?.checked || false;
        let isViewBillingEnabled = adminType.checked && !isPermissionRestricted;
        return (
            adminType.type == SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUPER_ADMIN ? (
                <div className={`permission-type-select ${isViewBillingEnabled ? '' : 'disabled'}`}
                onClick={() => !isViewBillingEnabled ? Utils.emptyFn : this.state.restrictionType == SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUB_ADMIN ? Utils.emptyFn : this.setAdminRestrictionType(SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.VIEW_BILLING)}
                data-restrictionType={SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.VIEW_BILLING}>

                    <div className="billing-checkbox">
                        <div>
                            <SkilltronUI.util.Checkbox cls="view-billing"
                                checked={viewBillingState}
                                disabled={!isViewBillingEnabled}
                            />
                        </div>

                        <div className="invite-preference-description ">
                            {S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.viewBilling")}
                        </div>
                        <div className="view-billing-tooltip">
                            <InfoIconTooltip tooltipMessage={S.getLocaleText("admin.userAdministration.userManipulationScreen.viewBillingToolTip")}/>
                        </div>
                    </div>
                </div>
            ) : null
        )
    },

    renderForOptionsAdmin: function(isPermissionRestricted){
        const manageUser = this.renderManageUserAdminOptions(isPermissionRestricted);
        const manageUserDefinedFields = this.renderManageUserDefinedFieldsOptions(isPermissionRestricted);
        const otherAdminPermissions = this.renderOtherAdminPermissions(isPermissionRestricted);
        if (!this.state.showAdminSettings) {
            return "";
        }

        let billingCtr = null;
        var superAdmin = {
            type: SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUPER_ADMIN,
            checked: this.state.restrictionType === SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUPER_ADMIN,
            name: S.getLocaleText("admin.userAdministration.userManipulationScreen.adminTypes.superAdmin")
        }

        if(!this.props.user.isRestrictedAdminUser()){
            billingCtr = this.renderViewBilling(superAdmin, isPermissionRestricted);
        }

        return <div className="admin-types-list">
                {manageUser}
                {manageUserDefinedFields}
                {otherAdminPermissions}
                {billingCtr}
                <div className="admininstration-scope">
                    {S.getLocaleText("admin.userAdministration.userManipulationScreen.administrationScope")}
                    {this.renderAdminRadioButton(isPermissionRestricted)}
                </div>
                </div>
    },

    renderAdminRadioButton: function(isPermissionRestricted){
        var adminTypes = [];
        var superAdmin = {
            value: SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUPER_ADMIN,
            label: S.getLocaleText("admin.userAdministration.userManipulationScreen.adminTypes.superAdmin")
        },
        subAdmin = {
            value: SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUB_ADMIN,
            label: S.getLocaleText("admin.userAdministration.userManipulationScreen.adminTypes.subAdmin")
        }
        if(!this.props.user.isRestrictedAdminUser()){
            adminTypes.push(superAdmin);
        }
        if (!this.props.includeButtons) {
            adminTypes.push(subAdmin);
        }
        return(
            <div className={`admin-radio-options ${isPermissionRestricted ? 'disabled' : ''}`}>
                <SkilltronUI.util.RadioGroup options={adminTypes}
                                             onChange={(e)=>isPermissionRestricted ? Utils.emptyFn : this.setAdminRestrictionType(e.value)} ctrCls={"admin-type"}
                                             value={this.state.restrictionType}/>
            </div>
        )
    },

    renderManageUserAdminOptions: function(isPermissionRestricted){
        let permissionForManageUser = [];
        let userManagementScopePermissions = [];
        const permissionTypeCls = 'manage-user-sub-perimission';
        const adminPermissions = this.state.allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        adminPermissions.forEach(function(permission){
            if(this.getAdminManageUserPermissions().contains(permission.permissionId)){
                permissionForManageUser.push(this.getPermissionCheckbox(permission,permissionTypeCls, isPermissionRestricted, this.enablePermissionForManageUser))
            }
            if(this.getUserManagementScopes().contains(permission.permissionId)){
                userManagementScopePermissions.push(this.getPermissionCheckbox(permission, permissionTypeCls, isPermissionRestricted, this.enablePermissionForManageUser))
            }
        },this);
        const scopeForManageUser = this.renderManageUserAdminScopeOptions(userManagementScopePermissions);

        return (
            <div className="all-manage-user">
                <div className="manage-user">
                    <div onClick={isPermissionRestricted ? Utils.emptyFn: this.enableOrDisableManageUserPermission}>
                    <SkilltronUI.util.Checkbox cls="enabled-status" checked={this.isAnyManageUserPermissionEnabled()} disabled={isPermissionRestricted}/>
                    </div>
                    <div className="heading-text">
                        {S.getLocaleText("admin.userAdministration.userManipulationScreen.permissions.manageUsers")}
                    </div>
                </div>
                {permissionForManageUser}
                {this.isAddOrEditUserPermissionEnable() && scopeForManageUser}
            </div>
        )
    },

    renderOtherAdminPermissions: function(isPermissionRestricted){
        const productPermissions = Skilltron.model.User.ProductPermissions;
        let otherAdminPermissions = [];
        const permissionTypecls = 'other-admin-permission';
        const adminPermissions = this.state.allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        adminPermissions.forEach(function(permission){
            if(this.getOtherAdminPermissions().contains(permission.permissionId)){
                if(permission.permissionId != productPermissions.MANAGE_TEAMS){
                    otherAdminPermissions.push(this.getPermissionCheckbox(permission,permissionTypecls, isPermissionRestricted, this.enablePermissionForManageUser))
                }
                else if(permission.permissionId == productPermissions.MANAGE_TEAMS && this.props.user.isLearningTeamsEnabled()){
                    otherAdminPermissions.push(this.getPermissionCheckbox(permission,permissionTypecls, isPermissionRestricted, this.enablePermissionForManageUser))
                }
            }
        },this)
        return otherAdminPermissions;
    },


    getUdfFieldForSubadminType: function(){
        let isPermissionRestricted = !this.props.user.hasProvidingAccessforAdminContext();
        if (!this.props.includeButtons && this.state.showAdminSettings && this.state.showContextPreferences && this.state.userDefinedFields.length > 0) {
            return <SkilltronUI.util.CascadingUserDefinedFieldsSelector allFieldsVisible={true}
                                                                        userDefinedFields={this.state.userDefinedFields}
                                                                        allowValuesMultiSelect={true}
                                                                        selectedFieldsAndValues={this.state.restrictionSelectionData}
                                                                        user={this.props.user}
                                                                        updateOnRender={true}
                                                                        ctrCls={"col-xs-6 noleft-padding udf-option"}
                                                                        fieldCls={"col-xs-12 no-padding "}
                                                                        udfFieldCls={"col-xs-4 no-padding "}
                                                                        containerCls={"user-search-udf-filter "}
                                                                        onChange={this.updateSelectedUdfValues}
                                                                        isDisabledEdit={isPermissionRestricted}
                                                                        />
        }
        return "";
    },

    getRoleForUser: function(contextInfo){
        let isPermissionRestricted = false;
        if(contextInfo.contextTypeId === Skilltron.app.AppHelper.UserContexts.SKILLMASTER)
        {
            isPermissionRestricted = !this.props.user.hasProvidingAccessforTrainerContext();
        } else if (contextInfo.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) {
            isPermissionRestricted = !this.props.user.hasProvidingAccessforAdminContext();
        } else {
            isPermissionRestricted = !this.props.user.hasProvidingAccessforLearnerContext();
        }
        return <div key={contextInfo.contextTypeId} className={"user-roles {0}".format(Skilltron.app.AppHelper.UserContexts.LEARNER !== contextInfo.contextTypeId && contextInfo.checked ? "checked" :"")}>
                    <div className="user-role-type" data-context={contextInfo.contextTypeId} onClick={!isPermissionRestricted ? this.changeContextSelection : Utils.emptyFn}>
                        <SkilltronUI.util.Checkbox cls="enabled-status" checked={contextInfo.checked} disabled={isPermissionRestricted}/>
                        <div className="share-preference-description">
                            {Skilltron.app.TerminologyHelper.curateTerms(contextInfo.contextName)}
                        </div>
                    </div>
                    {Skilltron.app.AppHelper.UserContexts.SKILLMASTER === contextInfo.contextTypeId && contextInfo.checked && this.renderPermissionForSkillMaster(contextInfo.permissions, isPermissionRestricted)}
                    {Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR === contextInfo.contextTypeId && contextInfo.checked && this.renderForOptionsAdmin(isPermissionRestricted)}
                </div>
    },

    renderRoleAndPermissionForUser: function(){
        var roles = [];
        this.state.allContextsAndPermissions.forEach(function(contextInfo){
            roles.push(this.getRoleForUser(contextInfo));
        }, this);

        var buttons = "";
        if (this.props.includeButtons) {
            buttons = (
                <div className="button-container">
                    <AppButton buttonCls="back-button" buttonLabel="common.goBack" buttonIconCls="icon-back"
                               clickHandler={this.props.onBack}/>
                    <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.props.onCancel}/>
                    <AppButton buttonLabel="common.doneButton" buttonIconCls="icon-okay"
                               disabled={!this.checkIfViewSelected()}
                               clickHandler={this.getContextAndPermissionsForSave}/>
                </div>);
        }

        return <div className="user-role-section">
                {roles}
                {this.getUdfFieldForSubadminType()}
                {buttons}
            </div>
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.userAdministration.fetchingPermissionMessage");
        return (<div className={"col-xs-12 user-admin-section"}>
            <div className="text-center center-message">
                <div className="loading-spinner"/>
                <br/>
                {message}
            </div>
        </div>)
    },

    mapPermissionWithUserContext: function () {
        var userInfo = this.props.userToManipulate;
        var allPermissionContext = this.props.allContextsAndPermissions;
        if (userInfo) {
            var userPermissions = [];
            if (userInfo.productPermissions?.length > 0) {
                userPermissions = userInfo.productPermissions.map(function (userPermission) {
                    return userPermission.permissionId;
                });
            }
            allPermissionContext.forEach(function (context) {
                if (userInfo.contexts) {
                    context.checked = userInfo.contexts.includes(context.contextTypeId);
                }
                if (userPermissions.length > 0) {
                    context.permissions.forEach(function (permission) {
                        permission.checked = userPermissions.contains(permission.permissionId);
                    });
                }
            });
        }
        return allPermissionContext;
    },

    handleContextPermission: function (permissions) {
        this.setState({
            allContextsAndPermissions: permissions,
            showAdminSettings: this.isAdminContextIsChecked(permissions),
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
        }, function () {
            if (this.props.includeButtons) {
                this.resetPermissionSelection(permissions);
            } else {
                if (this.props.allListTypeUserDefinedFields === null) { // Means this  was not passed in - get from DB
                    this.getOrganizationMetaFields();
                } else if (this.props.allListTypeUserDefinedFields.length > 0) {
                    this.initStateFromUserDefinedFields(this.props.allListTypeUserDefinedFields);
                }
            }
        })
    },

    isAllJourneyPermissionEnabled: function(){
        var skillmasterPermissions = this.state.allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.SKILLMASTER).permissions;
        var isOtherPermissionSelected = skillmasterPermissions?.some(function(permission){
            return this.getOtherJourneyProductPermissions().contains(permission.permissionId) && permission.checked
        },this)
        return isOtherPermissionSelected;
    },

    isCreateAIContentPermissionEnabled: function() {
        var skillmasterPermissions = this.state.allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.SKILLMASTER).permissions;
        var isOtherPermissionSelected = skillmasterPermissions?.find(function(permission){
            return permission.permissionId === Skilltron.model.User.ProductPermissions.CREATE_AI_CONTENT
        },this)
        return isOtherPermissionSelected.checked;
    },

    isAnyManageUserPermissionEnabled: function(){
        const adminPermissions = this.state.allContextsAndPermissions.find(x=>x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        const isPermissionSelected = adminPermissions?.some(function(permission){
            return this.getAdminManageUserPermissions().contains(permission.permissionId) && permission.checked
        },this)
        return isPermissionSelected;
    },

    isAddOrEditUserPermissionEnable: function(){
        let adminPermissions = this.state.allContextsAndPermissions.find(x=>x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        const productPermissions = Skilltron.model.User.ProductPermissions;
        let addOrEditUserPermission =  [productPermissions.ADD_NEW_USERS,
               productPermissions.EDIT_USERS];
        let isPermissionSelected = adminPermissions?.some(function(permission){
            return addOrEditUserPermission.contains(permission.permissionId) && permission.checked
        },this)
        return isPermissionSelected;
    },

    enableAllOtherJourney: function(){
        var isChecked = this.isAllJourneyPermissionEnabled();
        var allContextsAndPermissions = this.state.allContextsAndPermissions;
        var skillmasterPermissions = allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.SKILLMASTER).permissions;
        skillmasterPermissions?.forEach(function(permission){
            if(this.getOtherJourneyProductPermissions().contains(permission.permissionId) && !this.checkIsPermissionDisabled(permission.permissionId)){
                permission.checked = !isChecked;
            }
        },this)
        this.updateSelections(allContextsAndPermissions);
    },

    enableAllOtherAIContent: function(){
        let isChecked = false;
        const productPermissions = Skilltron.model.User.ProductPermissions;
        var allContextsAndPermissions = this.state.allContextsAndPermissions;
        var skillmasterPermissions = allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.SKILLMASTER).permissions;
        skillmasterPermissions?.forEach(function(permission){
            if(permission.permissionId === productPermissions.CREATE_AI_CONTENT){
                permission.checked = !permission.checked;
                isChecked = permission.checked;
            }
        },this);
        skillmasterPermissions?.forEach(function(permission){
            if(this.getOtherAIContentProductPermissions().contains(permission.permissionId)){
                permission.checked = isChecked;
            }
        },this)
        this.updateSelections(allContextsAndPermissions);
    },

    enableOrDisableManageUserPermission: function(){
        const isChecked = this.isAnyManageUserPermissionEnabled();
        const allContextsAndPermissions = this.state.allContextsAndPermissions;
        const adminPermissions = allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        adminPermissions?.forEach(function(permission){
            if(this.getAdminManageUserPermissions().contains(permission.permissionId)){
                permission.checked = !isChecked;
            }
            if(this.getUserManagementScopes().contains(permission.permissionId)) {
                permission.checked = !isChecked;
            }
        },this)
        this.updateSelections(allContextsAndPermissions);
    },

    changePermissionSelection: function (e) {
        e.stopPropagation();
        var me = this;
        var allContextsAndPermissions = this.state.allContextsAndPermissions,
            selectedPermissionId = parseInt(e.currentTarget.getAttribute("data-permission")),
            ProductPermissions = Skilltron.model.User.ProductPermissions;

        // Method to check if a certain context can be allowed even without its associated permissions
        var toIgnoreContextForPermission = function (permissionId) {
            var permissionsToCheck =
                [ProductPermissions.ADDING_SKILLS, ProductPermissions.ADDING_PROGRAMS, ProductPermissions.CREATE_JOURNEY, ...this.getOtherJourneyProductPermissions(), ...this.getOtherAIContentProductPermissions()];
            return permissionsToCheck.contains(permissionId);
        };

        allContextsAndPermissions.forEach(function (context) {
            var permissionsSelected = 0, toIgnoreContext = false;
            context.permissions.forEach(function (permission) {
                if (permission.permissionId === selectedPermissionId) {
                    if(!this.checkIsPermissionDisabled(permission.permissionId)){
                        permission.checked = !permission.checked;
                    }
                    toIgnoreContext = toIgnoreContextForPermission.call(this, permission.permissionId);
                }
                if (permission.checked) {
                    permissionsSelected += 1;
                }
            }, this);
            if (context.permissions[0].permissionId > 0) { // Means this context has an associated permission
                context.checked = (permissionsSelected > 0 || toIgnoreContext);
            }
        }, this);

        this.updateSelections(allContextsAndPermissions);
    },

    changeContextSelection: function (e) {
        e.stopPropagation();
        var allContextsAndPermissions = this.state.allContextsAndPermissions,
            contextId = parseInt(e.currentTarget.getAttribute("data-context")),
            UserContexts = Skilltron.app.AppHelper.UserContexts;

        var toIgnorePermissionForContext = function (contextTypeId) {
            return UserContexts.SKILLMASTER === contextTypeId;
        };

        allContextsAndPermissions.forEach(function (context) {
            if (contextId === context.contextTypeId) {
                context.checked = !context.checked;
                if (!context.checked) {
                    context.permissions.find(function (permission) {
                        permission.checked = false;
                    });
                } else if (!toIgnorePermissionForContext.call(this, contextId)) {
                    context.permissions.find(function (permission) {
                        if (permission.permissionId !== 0 && permission.permissionId == Skilltron.model.User.ProductPermissions.APP_ADMINISTRATION) { // Means a permission is associated with this context
                            permission.checked = true;
                        }
                    });
                }
                if(context.checked && contextId === UserContexts.ADMINISTRATOR && this.state.restrictionType === SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUB_ADMIN){
                    var skillmasterPermissions = allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.SKILLMASTER).permissions;
                    skillmasterPermissions?.forEach(function(permission){
                        if(this.getOtherJourneyProductPermissions().contains(permission.permissionId) && this.checkIsPermissionDisabled(permission.permissionId)){
                            permission.checked = false;
                        }
                    },this)
                }
            }
        }, this);
        this.updateSelections(allContextsAndPermissions);
    },


    updateSelections: function (allContextsAndPermissions) {
        var adminRestrictionsData = this.state.adminRestrictionsData;
        if (!this.isAdminContextIsChecked(allContextsAndPermissions)) {
            adminRestrictionsData.udfValues = [];
        }
        var restrictionType = (this.props.user.isRestrictedAdminUser()) ? SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUB_ADMIN : this.state.restrictionType
        this.setState({
            showAdminSettings: this.isAdminContextIsChecked(allContextsAndPermissions),
            restrictionType: restrictionType,
            showContextPreferences: restrictionType === SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUB_ADMIN,
            adminRestrictionsData: adminRestrictionsData
        });
        this.props.onSelectionChange(allContextsAndPermissions);
    },

    isAdminContextIsChecked: function (allContextsAndPermissions) {
        var UserContexts = Skilltron.app.AppHelper.UserContexts;
        var adminContext = allContextsAndPermissions.find(function (context) {
            return (context.contextTypeId === UserContexts.ADMINISTRATOR);
        });
        return adminContext && adminContext.checked;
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
        this.props.onSelected(data);
    },

    resetPermissionSelection: function (permissionList) {
        permissionList.forEach(function (context) {
            context.checked = false;
            context.permissions.forEach(function (permission) {
                permission.checked = false;
            });
        });
        this.setState({
            allContextsAndPermissions: permissionList
        });
    },

    getOrganizationMetaFields: function () {
        var me = this;
        var getUserDefinedFieldsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getOrganizationMetaFields"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(data);
                var listUdfs = [];
                data.forEach(function (field) {
                    var udf = new Skilltron.model.UserDefinedField(field);
                    if (udf.isListType()) {
                        listUdfs.push(udf);
                    }
                });
                me.initStateFromUserDefinedFields(listUdfs);
            }
        });
        getUserDefinedFieldsOperation.submitRequest();
    },

    initStateFromUserDefinedFields: function (listUdfs) {
        var selectedUdfData = [], me = this;
        if (me.state.adminRestrictionsData.udfValues) {
            var groupedUdfValues = me.state.adminRestrictionsData.udfValues.groupBy(function (udfValue) {
                return udfValue.fieldId;
            });
            groupedUdfValues.forEach(function (group) {
                var udfValue = listUdfs.find(function (udf) {
                    return parseInt(group.key) === udf.fieldId;
                });
                udfValue.listItemIds = group.values.map(function (value) {
                    return value.listItemId;
                });
                udfValue.fieldValues = group.values.map(function (value) {
                    return value.listItemId;
                });
                selectedUdfData.push(udfValue);
            });
        }
        if (me.props.user.dbPointer.toLowerCase() === "mnm" || me.props.user.dbPointer.toLowerCase() === "mnmqa") {
            listUdfs = me.reOrderUdfFields(listUdfs);
        }
        me.setState({
            restrictionSelectionData: selectedUdfData,
            userDefinedFields: listUdfs
        });
    },

    reOrderUdfFields: function (udfList) {
        var orderedUdfList = [];
        var mnmOrder = [7, 10, 9, 12, 2, 6, 3];
        mnmOrder.forEach(function (orderId) {
            udfList.forEach(function (udf) {
                if (udf.fieldId === orderId) {
                    orderedUdfList.push(udf);
                }
            });
        });
        return orderedUdfList;
    },

    updateSelectedUdfValues: function (updatedValues) {
        var adminRestrictionsData = this.state.adminRestrictionsData;
        adminRestrictionsData.udfValues = [];
        updatedValues.forEach(function (value) {
            value.fieldValues.forEach(function (fieldValue) {
                var existing = adminRestrictionsData.udfValues.find(function (udfValue) {
                    return udfValue.listItemId === fieldValue
                });
                if (!existing) {
                    adminRestrictionsData.udfValues.push({
                        fieldId: value.fieldId,
                        listItemId: fieldValue
                    });
                }
            });
        });
        this.props.onContextUpdate(adminRestrictionsData);
    },

    setAdminRestrictionType: function (data) {
        var adminRestrictionsData = this.state.adminRestrictionsData;
        var allAdministratorPermissions = this.state.allContextsAndPermissions.find(contextAndPermission =>
            contextAndPermission.contextTypeId == Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        if (data === SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUPER_ADMIN) {
            adminRestrictionsData.udfValues = [];
        }
        else if(data === SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUB_ADMIN){
            var allContextsAndPermissions = this.state.allContextsAndPermissions;
            var ProductPermissions = Skilltron.model.User.ProductPermissions;

            allContextsAndPermissions.find(function(context){
                return Skilltron.app.AppHelper.UserContexts.SKILLMASTER === context.contextTypeId;
            })?.permissions.forEach(function(permission){
                if((permission.permissionId === ProductPermissions.CONFIG_AND_SEQUENCE_OTHER_JOURNEYS || permission.permissionId === ProductPermissions.DELETE_OTHER_JOURNEYS) && permission.checked){
                    permission.checked = false;
                }
            })
            this.updateSelections(allContextsAndPermissions);
            if (allAdministratorPermissions !== null) {
                allAdministratorPermissions.forEach(permission => {
                    if (permission.permissionId == Skilltron.model.User.ProductPermissions.VIEW_BILLING) {
                        permission.checked = false;
                    }
                });
            }
        }
        else if (data === SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.VIEW_BILLING) {
            var allContextsAndPermissions = this.state.allContextsAndPermissions;

            if (allAdministratorPermissions !== null) {
                allAdministratorPermissions.forEach(permission => {
                if (permission.permissionId == Skilltron.model.User.ProductPermissions.VIEW_BILLING) {
                    permission.checked = !permission.checked;
                    this.props.onSelectionChange(allContextsAndPermissions);
                    }
                });
            }
            data = SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUPER_ADMIN;
        }
        this.setState({
            restrictionType: parseInt(data),
            showContextPreferences: (parseInt(data) === SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES.SUB_ADMIN),
            adminRestrictionsData: adminRestrictionsData
        });
    },

    setUdfTarget: function (updatedRestrictionUdfFields) {
        var adminRestrictionsData = this.state.adminRestrictionsData;
        adminRestrictionsData.udfValues = updatedRestrictionUdfFields;
        this.props.onContextUpdate(adminRestrictionsData);
    },

    checkIfViewSelected: function () {
        var disableButton = false;
        var allContextsAndPermissions = this.state.allContextsAndPermissions;
        allContextsAndPermissions.forEach(function (context) {
            if (context.checked) {
                disableButton = true;
            }
        });

        return disableButton;
    },

    renderManageUserAdminScopeOptions: function (permissions) {
        return <div className="admininstration-scope">
                    <div className="adminstation-scope-desc">
                        <div>{S.getLocaleText("admin.userAdministration.userManipulationScreen.userManagementScope")}</div>
                        <div>
                            <InfoIconTooltip
                                tooltipMessage = {S.getLocaleText("admin.userAdministration.userManipulationScreen.userManagementScopeToolTipMessage")}
                                tooltipCls = {"adminstation-scope-info"}
                                position = {Skilltron.model.PositionTypes.RIGHT}
                            />
                        </div>
                    </div>
                    {permissions}
                </div>
    },

    renderManageUserDefinedFieldsOptions: function (isPermissionRestricted) {
        let permissionForManageUDF = [];
        const productPermissions = Skilltron.model.User.ProductPermissions;
        const permissionTypeCls = 'manage-user-sub-perimission';
        const adminPermissions = this.state.allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        adminPermissions.forEach(function(permission) {
            if(this.getUserDefinedFieldsSubPermissions().contains(permission.permissionId)) {
                permissionForManageUDF.push(this.getPermissionCheckbox(permission, permissionTypeCls, isPermissionRestricted, this.handleSensitiveFieldPermissionChange))
            }
        }, this);
        return (
            <div className="all-manage-user">
                <div className="manage-user">
                    <div onClick={isPermissionRestricted ? Utils.emptyFn: this.handleManageUserDefinedFieldsPermissionChange}>
                        <SkilltronUI.util.Checkbox cls="enabled-status" checked={this.isManageUserDefinedFieldsEnabled() || this.isManageSensitiveFieldsEnabled()} disabled={isPermissionRestricted}/>
                    </div>
                    <div className="heading-text">
                        {this.getPermissionName(adminPermissions.find(x => x.permissionId === Skilltron.model.User.ProductPermissions.MANAGE_USER_DEFINED_FIELDS))}
                    </div>
                </div>
                {permissionForManageUDF}
            </div>
        );
    },

    isManageSensitiveFieldsEnabled: function() {
        const adminPermissions = this.state.allContextsAndPermissions.find(x=>x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        const isPermissionSelected = adminPermissions?.some(function(permission){
            return this.getUserDefinedFieldsSubPermissions().contains(permission.permissionId) && permission.checked
        },this)
        return isPermissionSelected;
    },

    isManageUserDefinedFieldsEnabled: function() {
        let manageUserDefinedFieldsPermissionID = Skilltron.model.User.ProductPermissions.MANAGE_USER_DEFINED_FIELDS;
        return this.state.allContextsAndPermissions.find(x=>x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions?.some(x =>x.permissionId ===  manageUserDefinedFieldsPermissionID && x.checked);
    },

    handleSensitiveFieldPermissionChange: function() {
        const isChecked = this.isManageSensitiveFieldsEnabled();
        const allContextsAndPermissions = this.state.allContextsAndPermissions;
        const adminPermissions = allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        adminPermissions?.forEach(function(permission){
            if(this.getUserDefinedFieldsSubPermissions().contains(permission.permissionId)){
                permission.checked = !isChecked;
            }
            if(!isChecked)
            {
                let manageUserDefinedFields = adminPermissions.find(x => x.permissionId === Skilltron.model.User.ProductPermissions.MANAGE_USER_DEFINED_FIELDS);
                manageUserDefinedFields.checked = true;
            }
        },this);
        this.updateSelections(allContextsAndPermissions);
    },

    handleManageUserDefinedFieldsPermissionChange: function() {
        let manageUserDefinedFieldsPermissionID = Skilltron.model.User.ProductPermissions.MANAGE_USER_DEFINED_FIELDS;
        const isChecked = this.state.allContextsAndPermissions
                            .find(x=>x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR)?.permissions
                            .some(x =>x?.permissionId ===  manageUserDefinedFieldsPermissionID && x?.checked) ?? false;
        const allContextsAndPermissions = this.state.allContextsAndPermissions;
        const adminPermissions = allContextsAndPermissions.find(x => x.contextTypeId === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR).permissions;
        adminPermissions?.forEach(function(permission){
            if([manageUserDefinedFieldsPermissionID].contains(permission.permissionId)){
                permission.checked = !isChecked;

                if(isChecked)
                {
                    let manageSensitiveFieldPermission = adminPermissions.find(x => x.permissionId === Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS);
                    manageSensitiveFieldPermission.checked = false;
                }
            }
        },this);
        this.updateSelections(allContextsAndPermissions);
    },    
});


SkilltronUI.view.admin.UserPermissionSelection.ADMIN_TYPES = {
    SUPER_ADMIN: 1,
    SUB_ADMIN: 2,
    VIEW_BILLING:3,
    ADD_NEW_USERS:4,
    EDIT_USERS:5,
    DELETE_USERS:6,
    VIEW_USERS:7,
    MANAGE_USER_DEFINED_FIELDS:8,
    MANAGE_USER_DEVICES:9,
    MANAGE_TEAMS:10,
    MANAGE_SENSITIVE_FIELDS:11
}
