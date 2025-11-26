const { default: BetaTag } = require("../../../components/BetaTag");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.RolePermissionsItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        permission: React.PropTypes.object,
        onPermissionCheck: React.PropTypes.func,
        onMetaDataChange: React.PropTypes.func,
        allRoleNames: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            permission: {},
            onMetaDataChange: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {};
    },

    renderBetaTag: function() {
        var betaPermissions = [
            Skilltron.model.CorpUser.SkillLevelPermissions.MANAGE_CLASSROOM_MODULES_COMPLETION,
            Skilltron.model.CorpUser.SkillLevelPermissions.DELETE_CLASSROOM_BATCHES
        ];
        if (betaPermissions.includes(this.props.permission.permissionId)) {
            return <BetaTag />;
        }
        return null;
    },

    render: function () {
        var ctrCls = "list-item app-level-role-item";
        if (this.props.permission.disabled) {
            ctrCls += " list-item-disabled not-clickable";
        }

        return (
            <li className={ctrCls} onClick={this.updateRoleEnabledStatus}>
                <SkilltronUI.util.Checkbox cls="enabled-status" checked={this.props.permission.checked}
                                           disabled={this.props.permission.disabled}/>
                <div className="app-level-role-description">
                    {Skilltron.app.TerminologyHelper.curateTerms(Skilltron.app.TerminologyHelper.replaceToConditionalTerms(this.props.permission.permissionName))}
                    {this.renderBetaTag()}
                </div>
                {this.checkAndRenderBuzzPermission()}
            </li>
        );
    },

    checkAndRenderBuzzPermission: function () {
        var toRender = "";
        if (this.isBuzzPermission() && this.props.permission.checked) {
            var buzzPermissionMetadataObject = (this.props.permission.permissionMetaData == null || this.props.permission.permissionMetaData == "") ? {
                postAt: Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER,
                postTo: []
            } : JSON.parse(this.props.permission.permissionMetaData);

            var postToItems = [
                {
                    value: 0,
                    display: S.getLocaleText("admin.appLevelRoles.permissionsItem.atProgramLevel"),
                    permissionLevel: Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER
                },
                {
                    value: 1,
                    display: S.getLocaleText("admin.appLevelRoles.permissionsItem.atSkillLevel").format(this.props.user.isK12Segment() ? S.getLocaleText("common.course") : S.getLocaleText("common.conditionalSkill")),
                    permissionLevel: Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER
                }
            ];
            if (!this.props.user.isK12Segment()) { // For Education flow posting-to-specific-user is not meaningful
                postToItems.push({
                    value: 2,
                    display: S.getLocaleText("admin.appLevelRoles.permissionsItem.atSpecificRoles"),
                    permissionLevel: Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER
                });
            }
            var defaultSelection = postToItems.findIndex(function (item) {
                return item.permissionLevel === buzzPermissionMetadataObject.postAt;
            });

            var rolesSelector = "";
            if (buzzPermissionMetadataObject.postAt === Skilltron.model.BuzzSharePreferenceTypes.SPECIFICUSER) {
                var roleItems = this.props.allRoleNames.map(function (item) {
                    return {
                        value: item,
                        label: item
                    };
                });
                rolesSelector = <SelectControl className="buzz-permission-dropdown" multi={true}
                                               backspaceToRemoveMessage=""
                                               value={buzzPermissionMetadataObject.postTo}
                                               options={roleItems} onChange={this.updateSelectedRolesAsPostTo}/>
            }

            toRender = (
                <div className="permission-level" onClick={(function (e) {e.stopPropagation()})}>
                    <div className="buzz-permission-level">
                        <SkilltronUI.util.Dropdown ctrCls="buzz-permission-dropdown" items={postToItems}
                                                   onSelect={this.changePostAtLevel}
                                                   defaultItemIndex={defaultSelection}/>
                    </div>
                    {rolesSelector}
                </div>);
        }
        return toRender;
    },

    updateRoleEnabledStatus: function () {
        if (!this.props.permission.checked && this.isBuzzPermission()) {
            var metaData = {
                postAt: Skilltron.model.BuzzSharePreferenceTypes.PROGRAMLEVELUSER,
                postTo: []
            };
            this.props.onMetaDataChange(this.props.permission.permissionId, JSON.stringify(metaData));
        } else {
            this.props.onMetaDataChange(this.props.permission.permissionId, "");
        }
        this.props.onPermissionCheck(!this.props.permission.checked, this.props.permission.permissionId);
    },

    isBuzzPermission: function () {
        return this.props.permission.permissionId === Skilltron.model.CorpUser.SkillLevelPermissions.ADDING_BUZZ ||
            this.props.permission.permissionId === Skilltron.model.CorpUser.SkillLevelPermissions.LEARNER_ADDING_BUZZ || this.props.permission.permissionId === Skilltron.model.K12User.CourseLevelPermissions.MAKE_FORUM_POSTS_TEACHER || this.props.permission.permissionId === Skilltron.model.K12User.CourseLevelPermissions.MAKE_FORUM_POSTS_STUDENT;
    },

    changePostAtLevel: function (selectedLevel) {
        var metaData = {
            postAt: selectedLevel.permissionLevel,
            postTo: []
        };

        this.props.onMetaDataChange(this.props.permission.permissionId, JSON.stringify(metaData));
    },

    updateSelectedRolesAsPostTo: function (selectedRoleItems) {
        var metaData = JSON.parse(this.props.permission.permissionMetaData);
        metaData.postTo = selectedRoleItems.map(function (item) {
            return item.value;
        });

        this.props.onMetaDataChange(this.props.permission.permissionId, JSON.stringify(metaData));
    }

});
