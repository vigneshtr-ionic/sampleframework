/**
 * Created by ragu on 23-05-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserReporteeSelection = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        parents: React.PropTypes.array, // Array of User instances
        editable: React.PropTypes.bool,
        allParents: React.PropTypes.array, // Array of User javascript objects
        onAddNewParent: React.PropTypes.func,
        onRemoveParent: React.PropTypes.func,
        users: React.PropTypes.array,
        managerType: React.PropTypes.number,
        currentUser: React.PropTypes.object.isRequired,
        reportees:React.PropTypes.array,
        isManager: React.PropTypes.bool,
        onRemoveReportee: React.PropTypes.func,
        onAddNewReportee: React.PropTypes.func,
        excludedUsers:React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            parents: [],
            allParents: [],
            editable: false,
            onAddNewParent: Utils.emptyFn,
            onRemoveReportee: Utils.emptyFn,
            onAddNewReportee: Utils.emptyFn,
            users: [],
            managerType: 0,
            reportees:[],
            isManager: false,
            excludedUsers:[]
        };
    },

    getInitialState: function () {
        return null;
    },

    render: function () {
        var reporteeItems = [], reporteeItemsDisplay = "";
        var reporteeList = this.getSortedUsersByUserFullName(this.props.reportees);
        reporteeList.forEach(function (reportee) {
            if (reportee.managerType != parseInt(this.props.managerType))
                return;
            if (!reportee.userFullName) {
                reportee.userFullName = "{0} {1}".format(reportee.firstName, reportee.lastName);
            }
            
            var deleteParentButton = "";
            if (this.props.editable) {
                deleteParentButton = <AppButton buttonIconCls="icon-close-delete" clickHandler={this.removeReportee} buttonData={reportee} />;
            }

            
            var key = "{0}-{1}".format(reportee.userId, reportee.managerType);
            reporteeItems.push(
                <li key={key} className={"list-item not-clickable email-type-preference-item"}>
                    <SkilltronUI.util.ThumbnailImage 
                        ctrCls = "reportee-thumbnail" 
                        imageUrl = {reportee.userImage}
                        renderText = {reportee.userFullName}/>
                    <div className="parent-full-name">
                        {reportee.userFullName}
                        {reportee.status == 2 ? (
                            <AppIcon
                                iconCls={"exclamation-octagon"}
                                iconColor={"red"}
                            />
                        ) : null}
                    </div>
                    {deleteParentButton}
                </li>);
        }, this);
        if (reporteeItems.length > 0) {
            reporteeItemsDisplay = (<ul className="parents-section-list input-item">{reporteeItems}</ul>);
        }

        var newReporteeInput = "";
        var managerLabel = S.getLocaleText("admin.userAdministration.userManipulationScreen.managerAddHeading");
        var reporteeLabel = S.getLocaleText("admin.userAdministration.userManipulationScreen.reporteeAddHeading");

        if (this.props.editable && (!this.props.isManager || reporteeItems.length < 1)) {
            newReporteeInput = ( 
                <div className="new-parent-addition-section">
                    <div className="selection-from-existing">
                        <AppButton buttonLabel={this.props.isManager ? managerLabel : reporteeLabel}
                                    buttonIconCls = {"icon-user"}
                                    buttonCls={"category-add-reportee cta-button"}
                                    clickHandler={this.addNewReportee} />
                    </div>
                </div>
            );
        }
        return (
            <div className={"parents-section-container " + this.props.ctrCls}>
                {reporteeItemsDisplay}
                {newReporteeInput}
            </div>);
    },

    getSortedUsersByUserFullName: function(usersArray){
        var sortedArray = [].concat(usersArray);
        sortedArray.sort(function(user1,user2){
            var nameA = "{0} {1}".format(user1.firstName, user1.lastName).toUpperCase();
            var nameB = "{0} {1}".format(user2.firstName, user2.lastName).toUpperCase();
            if (nameA < nameB) {
                return -1;
            }
            if (nameA > nameB) {
                return 1;
            }
            return 0;
        });
        return sortedArray;
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return this.props.isManager 
                    ?  S.getLocaleText("common.proceed") 
                    : S.getLocaleText("skillDetailedView.addLearners.searchWidgetProceedButton", null, selectedLearnerCount).format(selectedLearnerCount);
    },

    addNewReportee: function (e) {
        return Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"add-new-reportee-overlay"}>
                    <div className={"bg-overlay"}>
                        <SkilltronUI.util.UserSelectionWidget proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                              onProcessSelection={this.addSelectedUserToReporteeList}
                                                              onCancel={function () {
                                                                  Skilltron.app.AppHelper.hideUserAlert();
                                                              }}
                                                              userIdsToDisable = {this.props.reportees.map(function (user) {
                                                                return user.userId;
                                                              })}
                                                              extraQueryParams={{
                                                                  restrictToMyUsers: this.props.user.isRestrictedAdminUser()
                                                              }}
                                                              userIdsToExclude = {[this.props.currentUser.userId].concat(this.props.excludedUsers)}
                                                              user={this.props.user} 
                                                              allowMultiSelect={!this.props.isManager}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    addSelectedUserToReporteeList: function (selection) {
        var addedReporteeIds = this.props.reportees.map(function (user) { return user.userId; });
        for(var i = 0; i < selection.length; i ++) {
            var selectedUserId = selection[i].userId;
            if(!addedReporteeIds.contains(selectedUserId)){                
                    var userToAdd = Object.assign({}, selection[i]);
                    userToAdd.managerType = this.props.managerType;
                    userToAdd.userImage = selection[i].profilePic;
                    this.props.onAddNewReportee(userToAdd);
            }
        }
        Skilltron.app.AppHelper.hideUserAlert();
    },

    removeReportee: function (e, reportee) {
        this.props.onRemoveReportee(reportee);
    }
});