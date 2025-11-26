/**
 * Created by shanu on 01-04-2020.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.BannerItemDisplay = React.createClass({
    propTypes: {
        bannerObject: React.PropTypes.object.isRequired,
        bannerNumber: React.PropTypes.number.isRequired,
        onEdit: React.PropTypes.func,
        onDelete: React.PropTypes.func,
        onDragStart: React.PropTypes.func,
        onDragEnter: React.PropTypes.func,
        onDrop: React.PropTypes.func,
        isExpanded: React.PropTypes.bool,
        onExpand: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onEdit: Utils.emptyFn,
            onDelete: Utils.emptyFn,
            onDragStart: Utils.emptyFn,
            onDragEnter: Utils.emptyFn,
            onDrop: Utils.emptyFn,
            isExpanded: false,
            onExpand: Utils.emptyFn,
        };
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: false,
        };
    },

    render: function () {
        var bannerData = this.props.bannerObject, actionText = S.getLocaleText("admin.bannerManagement.noneText"), mobileImage = S.getLocaleText("admin.bannerManagement.noneText");
        if (bannerData.actionConfig && JSON.stringify(bannerData.actionConfig) !== "{}") {
            actionText = JSON.stringify(bannerData.actionConfig);
        }
        if (bannerData.mobileImageUrl) {
            mobileImage = <SkilltronUI.util.SlickImage imageUrl={bannerData.mobileImageUrl} ctrCls={"image-style"} draggable={"false"}/>;
        }
        return (
            <div className={"banner-item-container"}
                id={this.props.bannerObject.bannerId}
                draggable={!this.props.isExpanded}
                onDragStart={(e) => this.props.onDragStart(e, this.props.index)}
                onDragEnter={(e) => this.props.onDragEnter(e, this.props.index)}
                onDragEnd={this.props.onDrop}
                onDragOver={(e) => e.preventDefault()}>
            <AppButton buttonIconCls="reorder-icon" buttonCls={`reorder-icon ${!this.props.isExpanded ? "collapsed" : ""}`} isNewIcon={true}/>
            <li className={"banner-item"}>
                <div className={"banner-header"}>
                <div className={"banner-item-name"}>
                    {this.props.bannerObject.bannerName}
                </div>
                <div className={"banner-icons-container"}>
                    {this.props.isExpanded && <AppButton buttonCls="banner-edit-btn edit-icon" buttonIconCls="edit-icon" isNewIcon={true}
                               buttonData={bannerData} clickHandler={this.onEdit}/>}
                    {this.props.isExpanded && <AppButton buttonCls="banner-delete-btn delete-icon" buttonIconCls="trash-icon" isNewIcon={true}
                               clickHandler={this.displayDeleteConfirmation}/>}
                    <AppButton buttonIconCls={`${this.props.isExpanded ? `collapse-icon` : "expand-icon"}`} buttonCls="expand-collapse-icon" isNewIcon={true} clickHandler={()=>this.props.onExpand(this.props.bannerObject.bannerId)}/>
                </div>
                </div>
                <div className={`banner-details ${this.props.isExpanded ? `expand-banner` : ""}`}>
                <div className={"banner-image-web"}>
                    {S.getLocaleText("admin.bannerManagement.desktopBannerLabel")}
                    <SkilltronUI.util.SlickImage imageUrl={bannerData.imageUrl} ctrCls={"image-style"} draggable={"false"}/>
                </div>
                <div className={"banner-image-mobile"}>
                    {S.getLocaleText("admin.bannerManagement.mobileBannerLabel")}
                    {mobileImage}
                </div>
                <div className={"banner-action"}>{S.getLocaleText("admin.bannerManagement.url")}: {actionText}</div>
                {this.checkAndDisplayDeleteConfirmation()}
                </div>
            </li>
            </div>);
    },

    onEdit: function () {
        this.props.onEdit(this.props.bannerObject);
    },

    displayDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: true
        });
    },

    checkAndDisplayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.showDeleteConfirmation) {
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box decline-confirm-box "}
                                                                 displayNoButton={true}
                                                                 yesButtonText={S.getLocaleText("common.yesButton")}
                                                                 noButtonText={S.getLocaleText("common.noButton")}
                                                                 onSubmit={this.proceedToBannerDeletion}
                                                                 onCancel={this.cancelDeleteBanner}
                                                                 messageText={S.getLocaleText("admin.bannerManagement.removeBannerConfirmation").format(this.props.bannerObject.bannerName)}/>
            </SkilltronUI.util.LocalizedOverlay>;
        }
        return toRender;
    },

    proceedToBannerDeletion: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: false,
        }, function () {
            this.props.onDelete(this.props.bannerObject,this.props.bannerNumber);
        });
    },

    cancelDeleteBanner: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: false
        });
    }

});
