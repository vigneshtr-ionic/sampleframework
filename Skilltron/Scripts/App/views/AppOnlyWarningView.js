Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.AppOnlyWarningView = React.createClass({

    render: function () {

    	   var myButton;
    	   if(Heuristix.support.os.android){
	   		myButton =	(<div className="button-ctr">
		        			<img className="btn-mobile" src="Images/google_play_logo.png" onClick={this.jumpToGoogleStore} />
		        		</div>);	
    	   }
    	   else if(Heuristix.support.os.ios) {
	   		myButton =	(<div className="button-ctr">
		        			<img className="btn-mobile" src="Images/appstore_logo.png" onClick={this.jumpToAppStore} />
		        		</div>);    	   	
    	   }
    	   else {
	   		myButton =	(<div className="button-ctr">
		        			<img className="btn-mobile" src="Images/appstore_logo.png" onClick={this.jumpToAppStore} />
		        			<img className="btn-mobile" src="Images/google_play_logo.png" onClick={this.jumpToGoogleStore} />
		        		</div>);    	   	
    	   }
    	   var imageUrl = "Images/mobile_full.png";
    	   var headerText = "We are APP-ONLY on Mobile";
    	   var imgCtrCls = "";
    	   if(!Heuristix.support.isMobilePhone() && Heuristix.support.isTablet()) {
    	   	    imageUrl = "Images/App_Only_Wide.png";
                headerText = "We are APP-ONLY";
               imgCtrCls = "img-tablet";
		   }
	       return (<div className="mobile-landing-page-ctr">
	       				<div className="mobile-landing-page-primary">
			        		<div className="mobile-landing-page-header">
                                {headerText}
			        		</div>
			        		<div  className="image-ctr">
                                <SkilltronUI.util.SlickImage ctrCls={"img-mobile {0}".format(imgCtrCls)} imageUrl={imageUrl}/>
			        		</div>
			        	</div>
			        	<div className="mobile-landing-page-secondary">
			        		<div className="text-center text-sm">
			        			For the best experience on mobile,<br/>
			        			please use our app. 
			        		</div>	   
			        		{myButton}
			        	</div>		        		     		
	        	  </div>);
    },

    jumpToAppStore: function() {
    	var appOnlyConfig = LogoLoader.getLogoConfig().appOnlyConfig;
    	if(appOnlyConfig && appOnlyConfig.iOSAppLink) {
    		window.open(appOnlyConfig.iOSAppLink);
    	}
    },

    jumpToGoogleStore: function() {
    	var appOnlyConfig = LogoLoader.getLogoConfig().appOnlyConfig;
    	if(appOnlyConfig && appOnlyConfig.androidAppLink) {
    		window.open(appOnlyConfig.androidAppLink);
    	}
    }
});