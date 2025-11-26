Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.StudentParentSelection = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        parents: React.PropTypes.array, // Array of User instances
        editable: React.PropTypes.bool,
        allParents: React.PropTypes.array, // Array of User javascript objects
        onAddNewParent: React.PropTypes.func,
        onRemoveParent: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            parents: [],
            allParents: [],
            editable: false,
            onAddNewParent: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            selectedParentIdToAdd: null,
            newParentUserName: "",
            newParentPassword: "",
            newParentFirstName: "",
            newParentLastName: ""
        };
    },

    render: function () {
        var parentItems = [], parentItemsDisplay = "";
        this.props.parents.forEach(function (parentUser) {
            var deleteParentButton = "";
            parentUser = new Skilltron.model.User(parentUser); // Converting this as Userobject to access user class methods, since the newly added parent is not an User object.
            if (this.props.editable) {
                deleteParentButton = <AppButton buttonIconCls="icon-close-delete" clickHandler={this.removeParent}
                                                buttonData={parentUser.userId}/>;
            }

            // Multiple new parent users may all have the same userId 0
            var key = "{0}-{1}".format(parentUser.userId, parentUser.userName);
            parentItems.push(
                <li key={key} className="list-item not-clickable email-type-preference-item">
                    <AppIcon iconCls="icon-skill-master"/>
                    <div className="parent-full-name">
                        {parentUser.getFullName()}
                    </div>
                    {deleteParentButton}
                </li>);
        }, this);
        if (parentItems.length > 0) {
            parentItemsDisplay = (<ul className="parents-section-list input-item">{parentItems}</ul>);
        }

        var newParentInput = "";
        if (this.props.editable) {
            var existingParentsList = this.getExistingParentsList();

            newParentInput = (
                <div className="new-parent-addition-section">
                    {
                        existingParentsList.length > 0 ?
                            <div className="selection-from-existing">
                                <SelectControl className="parent-selector"
                                               placeholder={S.getLocaleText("admin.userAdministration.parentSelection.selectParentUserPlaceholder")}
                                               multi={false} value={this.state.selectedParentIdToAdd}
                                               options={this.getExistingParentsList()}
                                               onChange={this.addSelectedParentToList}/>
                            </div>
                            : ""
                    }
                    {
                        existingParentsList.length > 0 ?
                            <div className="or-label form-heading small-heading text-uppercase">{"or"}</div>
                            : ""
                    }
                    <div
                        className="add-new-parent-label form-heading small-heading">{S.getLocaleText("admin.userAdministration.parentSelection.newParentUser")}</div>
                    <div className="add-new-parent-form-ctr">
                        <div className="add-new-parent-form">
                            <div className="input-item">
                                <SkilltronUI.util.RequiredField ctrCls="half-width" labelItem={S.getLocaleText("admin.userAdministration.parentSelection.learntronUserName")}>
                                    <input type="text" value={this.state.newParentUserName}
                                           onChange={this.requestChange("newParentUserName")}
                                           placeholder={S.getLocaleText("admin.userAdministration.parentSelection.parentUserNameHeading")}/>
                                </SkilltronUI.util.RequiredField>
                                <SkilltronUI.util.RequiredField ctrCls="half-width" labelItem={S.getLocaleText("common.password")}>
                                    <input type="text" value={this.state.newParentPassword}
                                           onChange={this.requestChange("newParentPassword")}
                                           placeholder={S.getLocaleText("admin.userAdministration.parentSelection.parentPasswordPlaceholder")}/>
                                </SkilltronUI.util.RequiredField>
                            </div>
                            <div className="input-item">
                                <SkilltronUI.util.RequiredField ctrCls="half-width" labelItem={S.getLocaleText("admin.userAdministration.parentSelection.parentFirstNameHeading")}>
                                    <input type="text" value={this.state.newParentFirstName}
                                           onChange={this.requestChange("newParentFirstName")}
                                           placeholder={S.getLocaleText("admin.userAdministration.parentSelection.parentFirstNamePlaceholder")}/>
                                </SkilltronUI.util.RequiredField>
                                <div className="half-width">
                                    <div
                                        className="input-label-item">{S.getLocaleText("admin.userAdministration.parentSelection.parentLastNameHeading")}</div>
                                    <input type="text" className="half-width" value={this.state.newParentLastName}
                                           onChange={this.requestChange("newParentLastName")}
                                           placeholder={S.getLocaleText("admin.userAdministration.parentSelection.parentLastNamePlaceholder")}/>
                                    <AppButton buttonCls="half-width add-new-parent-form-save" buttonLabel={S.getLocaleText("admin.common.addParentLabel")}
                                               buttonIconCls="icon-join"
                                               clickHandler={this.addNewParentToList}
                                               disabled={!this.canAddNewParentToList()}/>
                                </div>
                            </div>
                        </div>

                    </div>
                </div>);
        }
        return (
            <div className={"parents-section-container " + this.props.ctrCls}>
                {parentItemsDisplay}
                {newParentInput}
            </div>);
    },

    getExistingParentsList: function () {
        var currentParentIds = this.props.parents.map(function (parent) {
            return parent.userId;
        });
        var existingParents = [];
        this.props.allParents.forEach(function (existingParent) {
            var userFullName = existingParent.userFullName;
            if(typeof existingParent.userFullName === "undefined")
            {
                userFullName = "{0} {1}".format(existingParent.firstName, existingParent.lastName);
            }
            if (!currentParentIds.contains(existingParent.userId.toString())) {
                existingParents.push({
                    value: existingParent.userId.toString(),
                    label: userFullName
                });
            }
        }, this);
        return existingParents;
    },

    /*setSelectedParentId: function (selectedParentId) {
        this.setState({
            selectedParentIdToAdd: selectedParentId
        });
    },*/

    addSelectedParentToList: function (selection) {
        var selectedParentId = selection.value;
        var selectedParent = this.props.allParents.find(function (parent) {
            // parent.userId is a string, as user objects come as a string from server-side
            return parseInt(parent.userId) === parseInt(selectedParentId);
        }, this);
        if (selectedParent) {
            var userConfig = Utils.extend({
                firstName: selectedParent.userFullName
            }, selectedParent); // Since selectedParent JS object has only userFullName property
            this.props.onAddNewParent(new Skilltron.model.K12User(userConfig));
        }
    },

    canAddNewParentToList: function () {
        return this.state.newParentUserName.length > 0 &&
            this.state.newParentPassword.length > 0 &&
            this.state.newParentFirstName.length > 0;
    },

    removeParent: function (e, parentUserId) {
        this.props.onRemoveParent(parentUserId);
    },

    addNewParentToList: function () {
        var currentParentIds = this.props.parents.map(function (parent) {
            return parent.userId;
        });
        var minParentId = Math.minOfArray(currentParentIds);
        var newParentUserId = minParentId > 0 ? -1 : minParentId - 1; // newParentUserId values to go as -1,-2,...

        var parentUserInfo = {
            userId: newParentUserId,
            userName: this.state.newParentUserName,
            password: this.state.newParentPassword,
            firstName: this.state.newParentFirstName,
            lastName: this.state.newParentLastName
        };
        this.setState({
            newParentUserName: "",
            newParentPassword: "",
            newParentFirstName: "",
            newParentLastName: ""
        }, function () {
            this.props.onAddNewParent(new Skilltron.model.K12User(parentUserInfo));
        });
    }

});