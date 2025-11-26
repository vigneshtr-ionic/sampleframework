import {setRefreshProgram} from "../redux/actions/program/ProgramActions";
import {connect} from "react-redux";
import {setRefreshSkill} from "../redux/actions/skill/SkillActions";
import {setRefreshModule} from "../redux/actions/module/ModuleActions";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.");

const UserProfileView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        userData: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        onCancel: React.PropTypes.func,
        onSave: React.PropTypes.func,
        onDone: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            onSave: Utils.emptyFn,
            onDone: Utils.emptyFn
        };
    },
    clearCacheOnSkillMasterListScreens() {
        this.props.setRefreshProgram({
            refreshProgram: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
        this.props.setRefreshModule({
            refreshModule: true
        })
    },

    render: function () {
        var disallowPasswordChange = this.props.userData.toDisallowPasswordChange(this.props.userContext),
            disallowProfileUpdate = this.props.userData.toDisallowProfileUpdate(this.props.userContext);

        // Rendering in below DOM strcuture to reuse User Edit screen done for Admin module
        return (
            <div className="row v-span-viewport-below-top-bar admin-view-container user-profile-view">
                    <SkilltronUI.view.admin.UserManipulationScreen key={new Date().valueOf()}
                                                                   user={this.props.userData}
                                                                   isUserView={true}
                                                                   disallowPasswordChange={disallowPasswordChange}
                                                                   disallowProfileUpdate={disallowProfileUpdate}
                                                                   onDone={this.updateUserDetail}
                                                                   editedUserId={this.props.userData.userId}
                                                                   isUserCreation={false}
                                                                   onCancel={this.backToHome}
                                                                   fromProfile={true}
                                                                   handleUserImageOrStyleUpdation={this.props.handleUserImageOrStyleUpdation}
                                                                   />
            </div>);
    },

    updateUserDetail: function (isCreation, updatedUser, navigateToHome = true) {
        this.props.onSave(updatedUser);
        if(navigateToHome){
            this.backToHome();
        }
    },

    backToHome: function () {
        var redirectTo = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH);
        if (!redirectTo) {
            redirectTo = this.props.userData.getStartPageForUser(this.props.userContext);
        }
        this.clearCacheOnSkillMasterListScreens();
        Skilltron.app.AppHelper.navigateToUrl(redirectTo);
    }
});
const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshProgram: (data) => dispatch(setRefreshProgram(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
})
SkilltronUI.view.UserProfileView = connect(null, mapDispatchToProps)(UserProfileView);
