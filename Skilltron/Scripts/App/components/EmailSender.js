SkilltronUI.EmailSender = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        ctrCls:React.PropTypes.string,
        onCancel:React.PropTypes.func,
        onSend:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls:"",
            onCancel:Utils.emptyFn,
            onSend:Utils.emptyFn
        };
    },


    getInitialState: function () {
        return {
            emailID:this.props.user.email,
            invalidEmail:false
        };
    },

 

    setEmail:function(event){
        this.setState({
            emailID:event.target.value
        });
    },


    validateEmail:function(){
        var me=this;
        if(/^\w+([\.-]?\w+)*@\w+([\.-]?\w+)*(\.\w{2,3})+$/.test(this.state.emailID)){
            this.setState({
                invalidEmail:true
            },function(){
                setTimeout(function(){
                    me.setState({
                        invalidEmail:false
                    })
                },3000)
            })
        }
        return;
        
    },

    render:function(){
        var toRender;

            toRender = (
                    <div className={"new-section-container email-container {0}".format(this.props.ctrCls)}>
                        <div className="header">
                            <div className="title">Enter Email ID to Send the Users Data</div>
                            {this.state.invalidEmail ? <div className="email-error-text text-danger">  S.getLocaleText("emailSender.errorText") </div> : ""}
                        </div>
                     
                            <input type="text" onChange={this.setEmail}
                                                    className="section-name"
                                                    placeholder="Enter Email ID Here"
                                                    value={this.state.emailID}
                                                    onBlur={this.validateEmail}/>
                        <div className="button-container email-btn-container">
                            <AppButton buttonLabel="Send"
                                       buttonCls="text-uppercase action"
                                       buttonData={false}
                                       clickHandler={this.props.onSend}
                                       disabled={this.state.invalidEmail}
                            />
                            <AppButton buttonLabel="Cancel"
                                       buttonCls="text-uppercase cancellation"
                                       buttonData={false}
                                       clickHandler={this.props.onCancel}
                            />
                        </div>
                    </div>
            );
        return toRender;
    }

});
