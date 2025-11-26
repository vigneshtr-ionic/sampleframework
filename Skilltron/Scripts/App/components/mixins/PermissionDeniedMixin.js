Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.PermissionDeniedMixin = {
    getInitialState: function() {
        return {
            permissionDenied:false
        };
    },


    renderNoPermission: function (item) {
        item=item || "Item";
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="trainer-listing-overlay">
                <div className="permission-denied-alert">
                    <div className="message">
                        You do not have permission to access this {item}
                    </div>
                    <AppButton buttonCls="dismiss-btn" buttonLabel={"Dismiss"} buttonIconCls={"icon-close-delete"}
                        clickHandler={this.hidePermissionDenied} />
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        )

    },

    showPermissionDenied:function(){
        this.setState({
            permissionDenied:true
        });
    },

    hidePermissionDenied:function(e){
        e.stopPropagation();
        e.preventDefault();
        this.setState({
            permissionDenied:false
        });
    }
};

