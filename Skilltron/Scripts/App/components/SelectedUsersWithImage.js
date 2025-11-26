import React from "react";

class SelectedUsersWithImage extends React.Component {

    renderUserCard = () => {
        const {selectedUsers,updateSelectedUsers,readonly, userDisplayCount, showCloseMark} = this.props;
        let userCard = "";
        userCard = selectedUsers?.slice(0,userDisplayCount).map((user)=>{
            return(
                <div className={`user-card ${readonly ? "read-only" : " "}`}>
                    <SkilltronUI.util.ThumbnailImage ctrCls={"user-thumbnail-overlay"}
                        renderText={user.userName}
                        imageUrl={Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.profilePic)}/>
                    <div className="user-name">{user.userName}</div>
                    {showCloseMark &&
                     <AppButton
                        buttonCls={"user-close-btn"}
                        buttonIconCls="corp-close-icon"
                        buttonIconCtrCls="close-btn-icon"
                        isNewIcon={true}
                        clickHandler={()=>updateSelectedUsers(user)}
                    />
                    }
                </div>);
        });

        return userCard;
    }

    renderUserCount = () => {
        const{selectedUsers,userDisplayCount}=this.props;

        return selectedUsers.length > userDisplayCount ?
            <div className="user-count-ctr">...<span className="user-count">{selectedUsers.length - userDisplayCount}</span></div> : ''
    }

    render() {
        return (
            <div className="user-card-container">
                {this.renderUserCard()}
                {this.renderUserCount()}
            </div>
        );
    }
}


SelectedUsersWithImage.propTypes = {
    selectedUsers : React.PropTypes.array,
    updateSelectedUsers : React.PropTypes.func,
    readonly: React.PropTypes.bool,
    userDisplayCount: React.PropTypes.number,
    showCloseMark: React.PropTypes.bool
}

SelectedUsersWithImage.defaultProps = {
    selectedUsers : [],
    updateSelectedUsers : Utils.emptyFn,
    readonly: false,
    userDisplayCount: 5, //set default user display count to 5
    showCloseMark: true
}

export default SelectedUsersWithImage;
