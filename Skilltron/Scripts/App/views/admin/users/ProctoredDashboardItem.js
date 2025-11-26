Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ProctoredDashboardItem = React.createClass({

    propTypes: {
        user: React.PropTypes.object,
        onToggle: React.PropTypes.func,
        isSelected: React.PropTypes.bool,
        verificationStatus: React.PropTypes.number,
    },
    
    onToggle: function(){
        this.props.onToggle(this.props.user, !this.props.isSelected);
    },

    renderTagView: function(){
        var toRender = null;
        switch(this.props.verificationStatus){
            case Skilltron.model.ProctoredVerificationStatus.PENDING_CAPTURE:
                toRender = (
                    <span className="tag pending-capture">
                        {S.getLocaleText("admin.proctoredApprovalView.pendingCapture")}
                    </span>
                );
                break;
            case Skilltron.model.ProctoredVerificationStatus.PENDING_APPROVAL:
                toRender =  (
                    <span className="tag pending-approval">
                        {S.getLocaleText("admin.proctoredApprovalView.pendingApproval")}
                    </span>
                );
                break;
            case Skilltron.model.ProctoredVerificationStatus.APPROVED:
                toRender =  (
                    <span className="tag approved">
                        {S.getLocaleText("admin.proctoredApprovalView.approved")}
                    </span>
                );
                break;
            case Skilltron.model.ProctoredVerificationStatus.REJECTED:
                toRender =  (
                    <span className="tag rejected">
                        {S.getLocaleText("admin.proctoredApprovalView.rejectedTwo")}
                        {
                            !!this.props.user.reason && (
                                <AppIcon ctrCls="icon-info" iconCls="corp-info-icon" isNewIcon={true}/>
                            )
                        }
                        {
                            !!this.props.user.reason && (
                                <div className={"info-text"}>
                                    <div className={"text"}>
                                        <span>{S.getLocaleText("admin.proctoredApprovalView.reason")}<br></br></span>
                                        {this.props.user.reason}
                                    </div>
                                </div>
                            )
                        }
                    </span>
                );
                break;
            case Skilltron.model.ProctoredVerificationStatus.REQUEST_UPDATE:
                toRender = (
                    <span className="tag request-update">
                        {S.getLocaleText("admin.proctoredApprovalView.requestUpdate")}
                        {!!this.props.user?.rejectReason && (
                            <span className="request-update-tooltip">
                                <AppIcon ctrCls="icon-info" iconCls="corp-info-icon" isNewIcon={true}/>
                                <div className={"info-text"}>
                                    <div className={"text"}>
                                        <span>{S.getLocaleText("admin.proctoredApprovalView.reason")}<br></br></span>
                                        {this.props.user?.rejectReason}
                                    </div>
                                </div>
                            </span>
                        )}
                    </span>
                );
                break;
        }
        return toRender;
    },   

    render: function () {
        var user = this.props.user;
        return (
            <div className="user">
                <SkilltronUI.util.Checkbox
                    disabled={false}
                    checked={this.props.isSelected}
                    onCheckboxChange={this.onToggle}
                    className="user-select-checkbox" />
                <div className={"card {0}".format(this.props.isSelected ? " selected ":"")} 
                    onClick={this.onToggle}>
                    <SkilltronUI.util.ThumbnailImage 
                        imageUrl={user.imageUrl}
                        ctrCls="profile"
                        renderText={user.userFullName}
                    />
                    <div className="detailed-container">
                        <div className="detail">
                            <span className="title">{S.getLocaleText("admin.proctoredApprovalView.name")}</span>:
                            <span className="value" title={user.userFullName}> {user.userFullName}</span>
                        </div>
                        <div className="detail">
                            <span className="title">{S.getLocaleText("admin.proctoredApprovalView.userId")}</span>:
                            <span className="value" title={user.userName}> {user.userName}</span>
                        </div>
                        <div className="detail">
                            <span className="title">{S.getLocaleText("admin.proctoredApprovalView.status")}</span>:
                            {this.renderTagView()}
                        </div>
                    </div>
                </div>
            </div>
        );
    }
});