Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.CopyToClipBoard = React.createClass({
    propTypes:{
        sharableLinkUrl: React.PropTypes.string.isRequired,
        ctrCls:React.PropTypes.string,
        toolTipMessage:React.PropTypes.string,
        clickToCopyText: React.PropTypes.string
    },

    getDefaultProps: function(){
        return{
            ctrCls:"",
            toolTipMessage: ""
        }
    },

    getInitialState: function () {
      return {
        isUrlCopied: false
      }
    },

    getSharableLink: function(e){
        var me = this;
        e.stopPropagation();
        me.setState({
            isUrlCopied: true
        })
        if(!!this.props.clickToCopyText){
            copyToClipboard(this.props.clickToCopyText);
            setTimeout(function () {
                me.setState({
                    isUrlCopied: false
                })
            }, 3000);
            return
        }
        var getSharableLink = new Heuristix.AjaxCaller({
            serviceUrl: this.props.sharableLinkUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (resp) {
                var response = JSON.parse(resp);
                copyToClipboard(response);
                setTimeout(function () {
                    me.setState({
                        isUrlCopied: false
                    })
                }, 3000);
            }
        });
        getSharableLink.submitRequest();
    },

    render: function(){
        return <SkilltronUI.util.Tooltip
                    message={this.state.isUrlCopied ? S.getLocaleText("copyToClipboard.copiedLabel")
                                                    : this.props.toolTipMessage?.length == 0 ? S.getLocaleText("copyToClipboard.copyLinkLabel") 
                                                                                                           : this.props.toolTipMessage} 
                    position={"bottom"} 
                    ctrCls={"copy-to-clipboard {0} {1}".format(this.state.isUrlCopied? "copied" : "",this.props.ctrCls)}>
                
                    {this.state.isUrlCopied ? <div className="copied-cls"><AppIcon iconCls="icon-correct"/></div>
                                            : <AppButton buttonCls={"copy-btn {0}".format(this.props.ctrCls)} buttonIconCls="icon-copy-url" clickHandler={this.getSharableLink} isNewIcon={true}/>}
                </SkilltronUI.util.Tooltip>
    }
})

