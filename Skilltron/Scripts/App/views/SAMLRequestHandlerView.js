Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.SAMLRequestHandlerView = React.createClass({

    propTypes: {
        SAMLRequest: React.PropTypes.string,
        RelayState: React.PropTypes.string,
        isNewMoocV2Enabled :React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            SAMLRequest: "",
            RelayState: "",
            isNewMoocV2Enabled:false
        };
    },

    componentDidMount: function () {
        var relayState=this.props.relayState === "0" ? "" : this.props.relayState;
        if(this.props.isNewMoocV2Enabled !=null && this.props.isNewMoocV2Enabled)
        {
            var relayStateParam=encodeURIComponent(relayState)
            var accessToken=encodeURIComponent(Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"))
            var redirectionUrl = Skilltron.app.AppHelper.getSsoServiceAPIUrl(`identityprovider/singlesignon?accessToken=${accessToken}&RelayState=${relayStateParam}&SAMLRequest=${encodeURIComponent(this.props.samlRequest)}`)
            window.location.href= redirectionUrl
        }
        else
        {

            var serviceUrl = Skilltron.app.AppHelper.getSAMLAuthMicroServiceAPIUrl("api/auth/performSAMLAuth");
            var loginRequest = {
                SAMLRequest: this.props.samlRequest,
                RelayState: relayState
            };

            var loginOperation = new Heuristix.AjaxCaller({
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                serviceUrl: serviceUrl,
                callback: function (data) {
                    var response = JSON.parse(data);
                    window.document.open();
                    window.document.write(response);
                    window.document.close();
                },
                parameterString: JSON.stringify(loginRequest)
            });
            loginOperation.submitRequest();
        }
    },

    render: function () {
        return <SkilltronUI.util.EmptyDataView displayMsg={"Processing your request..."}
            iconCls="icon-more" />;
    }
});
