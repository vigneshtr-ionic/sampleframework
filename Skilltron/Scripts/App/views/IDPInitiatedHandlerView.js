Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.IDPInitiatedHandlerView = React.createClass({

    propTypes: {
        RelayState: React.PropTypes.string,
        lp: React.PropTypes.string,
        disprzConfigId: React.PropTypes.any
    },

    getDefaultProps: function () {
        return {
            RelayState: "",
            lp : "",
            disprzConfigId : 0
        };
    },

    componentDidMount: function () {
        if(this.props.disprzConfigId !=null && this.props.disprzConfigId)
        {
            window.location.href =Skilltron.app.AppHelper.getSsoServiceAPIUrl(`identityprovider/initiatesinglesignon/${this.props.disprzConfigId}?accessToken=${encodeURIComponent(Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"))}`+ (this.props.relayState !== "0" && this.props.relayState !="" ? `&RelayState=${this.props.relayState}` : ''));
        }
        else
        {
            var serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/user/performidpInitiatedAuth");

            var loginRequest = {
                lp: this.props.lp,
                RelayState: this.props.relayState === "0" ? "" : this.props.relayState
            };

            var loginOperation = new Heuristix.AjaxCaller({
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
