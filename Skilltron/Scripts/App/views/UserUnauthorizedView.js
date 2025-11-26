Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.UserUnauthorizedView = React.createClass({

    propTypes: {
        requestedPath: React.PropTypes.string,
        bypassAppOnlyDisplay: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return  {
            requestedPath: "",
            bypassAppOnlyDisplay: false
        };
    },

    navigateToLogin: function () {
        if (this.props.bypassAppOnlyDisplay === true) {
            Skilltron.app.AppHelper.navigateToUrl("/mode/{0}".format(btoa("bypassAppOnlyDisplay")));
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/"); // Default behavior
        }
        if (this.props.requestedPath && this.props.requestedPath.length > 0) {
            var requestedPath = this.props.requestedPath;
            setTimeout(function () {
                localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, requestedPath);
            }, 1000);
        }
    },

    render: function () {
        return (
            <div className="center-message text-center">
                {S.getLocaleText("userUnauthorizedView.notAuthorized")}
                <br/><br/>
                <AppButton buttonLabel={S.getLocaleText("userUnauthorizedView.loginNowButtonLabel")}
                           clickHandler={this.navigateToLogin} />
            </div>);
    }
});
