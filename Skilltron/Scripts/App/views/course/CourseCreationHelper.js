Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.CourseCreationHelper = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        programId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number,
        courseData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        onCreate: React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCreate: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            courseData: this.props.courseData,
            allCourseRoles: [],
            courseRoleAlias: ""
        }
    },

    componentDidMount: function () {
        if (this.state.courseData.isNew()) {
            var me = this;

            var getAllCourseRolesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getSkillRoles/{0}"
                    .format(this.props.userContext)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var allCourseRoles = JSON.parse(data);
                    if (allCourseRoles.length > 0) {
                        me.setState({
                            allCourseRoles: allCourseRoles,
                            courseRoleAlias: allCourseRoles[0].roleName
                        });
                    }
                }
            });
            getAllCourseRolesOperation.submitRequest();
        }
    },

    render: function () {
        var ctrCls = this.props.ctrCls +
            " col-xs-12 col-sm-offset-1 col-sm-10 col-md-offset-2 col-md-8 col-lg-offset-3 col-lg-6 " +
            " data-input-form skills-details-input-form";
        var courseRoleDropdownField = "", title = "";
        if (this.state.courseData.isNew()) {
            title = S.getLocaleText("coursesView.creation.heading");

            var skillPermissionsInfo = "";
            if (this.state.courseRoleAlias) {
                skillPermissionsInfo = (
                    <div className="input-item permissions-display">
                        <AppIcon ctrCls="info-icon" iconCls="icon-info"/>
                        <div className="display-text">{this.displayCoursePermissions()}</div>
                    </div>);
            }

            var courseRoleNames = this.state.allCourseRoles.map(function (role) {
                return role.roleName;
            });
            var selectedCourseRoleIndex = 0,
                index = this.state.allCourseRoles.findIndex(function (courseRole) {
                    return courseRole.roleName === this.state.courseRoleAlias;
                }, this);
            if (index >= 0) {
                selectedCourseRoleIndex = index;
            }

            courseRoleDropdownField = (
                <div className="input-item">
                    <SkilltronUI.util.RequiredField labelItem={S.getLocaleText("coursesView.creation.roleSelectionText")} ctrCls="half-width">
                        <SkilltronUI.util.Dropdown items={courseRoleNames} onSelect={this.setCourseRole}
                                                   defaultItemIndex={selectedCourseRoleIndex}/>
                    </SkilltronUI.util.RequiredField>
                    {skillPermissionsInfo}
                </div>);
        } else {
            title = S.getLocaleText("coursesView.creation.updateCourseHeading");
        }

        var canCreate = this.state.courseData.name.length > 0 && this.state.courseData.imageUrl.length > 0 && !this.state.courseData.imageUrl.startsWith("http");

        return (
            <div className={ctrCls}>
                <div className="text-center form-heading">{title}</div>
                <div className="input-item">
                    <div className="input-label-item">
                        {S.getLocaleText("coursesView.creation.courseNameField")}
                    </div>
                    <SkilltronUI.util.ExpandingTextArea rows="1" ctrCls="input-item" onChange={this.onNameChange}
                                                        placeholder={S.getLocaleText("coursesView.creation.courseNameFieldPlaceHolder")}
                                                        isRequired={true} value={this.state.courseData.name}
                                                        focused={true}/>
                </div>

                <SkilltronUI.util.RequiredField ctrCls="input-item" labelItem={S.getLocaleText("coursesView.creation.courseImageField")}>
                    <SkilltronUI.util.ImageSelectorAndCropper
                        defaultImageUrl={this.state.courseData.imageUrl}
                        label={S.getLocaleText("coursesView.creation.imageInputField")}
                        allowedAspectRatio={(4 / 3)} onReady={this.setCourseImage}
                        autoCropArea={1} onSelectionCancelled={this.removeCourseImage}
                        onImageError={this.removeCourseImage} />
                </SkilltronUI.util.RequiredField>
                { courseRoleDropdownField }
                <div className="button-container text-center">
                    <AppButton buttonLabel="common.cancelButton"
                               buttonCls="secondary-button text-uppercase" buttonIconCls="icon-close-delete"
                               clickHandler={this.props.onCancel}/>
                    <AppButton buttonLabel={this.props.courseData.isNew() ? "common.createButton" : "common.saveButton"}
                               buttonCls="action text-uppercase"
                               buttonIconCls={this.props.courseData.isNew() ? "icon-add" : "icon-save"}
                               clickHandler={this.saveCourse} disabled={!canCreate}/>
                </div>
            </div>);
    },

    onNameChange: function (newText) {
        var courseData = this.state.courseData;
        courseData.setName(newText);
        this.setState({
            courseData: courseData
        });
    },

    setCourseImage: function (skillImageDataUrl) {
        var courseData = this.state.courseData;
        courseData.setImageUrl(skillImageDataUrl);
        this.setState({
            courseData: courseData
        });
    },

    removeCourseImage: function () {
        this.setCourseImage("");
    },

    setCourseRole: function (roleName) {
        this.setState({
            courseRoleAlias: roleName.label
        })
    },

    displayCoursePermissions: function () {
        var skillRoleInfo = this.state.allCourseRoles.find(function (skillRole) {
            return skillRole.roleName === this.state.courseRoleAlias;
        }, this);
        var permissionNames = skillRoleInfo.permissions.map(function (permission) {
            return Skilltron.app.TerminologyHelper.curateTerms(permission.permissionName);
        });
        return S.getLocaleText("coursesView.creation.noteText").format(permissionNames.join(", "));
    },

    saveCourse: function () {
        var msg = this.props.courseData.isNew() ? S.getLocaleText("coursesView.creation.creationInProgress") :
            S.getLocaleText("coursesView.creation.updateInProgress");
        Skilltron.app.AppHelper.showLoadingMask({text: msg});

        var me = this;
        if (this.props.courseData.isNew()) {
            var courseToCreate = Utils.extendIf({
                courseUserRoleName: this.state.courseRoleAlias,
                userContext: this.props.userContext,
                programId: this.props.programId
            }, this.state.courseData);

            var createModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/create"),
                parameterString: JSON.stringify(courseToCreate),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var newCourseId = JSON.parse(data);
                    me.state.courseData.setCourseId(newCourseId);
                    me.props.onCreate(me.state.courseData);
                }
            });
            createModuleOperation.submitRequest();
        } else {
            var courseToSave = Utils.extendIf({
                userContext: this.props.userContext,
                programId: this.props.programId
            }, this.state.courseData);

            var saveModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/update"),
                parameterString: JSON.stringify(courseToSave),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.props.onCreate(me.state.courseData);
                }
            });
            saveModuleOperation.submitRequest();
        }
    }
});
