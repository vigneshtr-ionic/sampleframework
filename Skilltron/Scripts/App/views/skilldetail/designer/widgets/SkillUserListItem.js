Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.SkillUserListItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        clickHander: React.PropTypes.func,
        isSelectable: React.PropTypes.bool,
        showRoleNameForUser: React.PropTypes.bool
    },
    getDefaultProps: function () {
        return {
            clickHander: Utils.emptyFn,
            isSelectable: true,
            showRoleNameForUser: false
        }
    },

    render: function () {
        var nameChar = this.props.user.profilePic == null ? Skilltron.model.User.getProfileAlias(this.props.user.userFullName) : "";
        var extraCls = this.props.user.isSelected ? "selected" : "";
        var attrs = {}, userFullName = this.props.user.userFullName;
        if (this.props.user.userStatus === Skilltron.model.User.UserStatus.INACTIVE) {
            extraCls += " inactive-user";
            attrs.title = "This user is inactive.";
            userFullName = "{0} ({1})".format(userFullName, "inactive");
        }
        return (
            <div className={"skill-user-listing-item skill-user-thumbnail-list {0}".format(extraCls)}
                 onClick={this.props.clickHander} {...attrs}>
                {this.props.user.profilePic == null ? <div className="round-thumbnail">
                        <div className="thumbnail-name">
                            {nameChar}
                        </div>
                    </div> :
                    <div className="round-thumbnail large-thumbnail"
                         style={{backgroundImage: "url({0})".format(Skilltron.app.SimpleFileHelper.getThumbnailUrl(this.props.user.profilePic))}}/>}
                <div className="user-details">
                    <div className="user-name">{userFullName}</div>
                    {this.props.showRoleNameForUser ? <div>{this.props.user.roleName}</div> : ""}
                </div>
            </div>);
    }
});