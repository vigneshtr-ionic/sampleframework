SkilltronUI.util.ScoreMeter = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        min: React.PropTypes.number,
        max: React.PropTypes.number,
        value: React.PropTypes.number,
        showValueText: React.PropTypes.bool,
        showStartAndEnd: React.PropTypes.bool,
        startText: React.PropTypes.string,
        endText: React.PropTypes.string,
        isProgressView: React.PropTypes.bool,
        isPointerIcon: React.PropTypes.bool,
        pointerIconCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            min: 0,
            max: 100,
            value:0,
            showValueText: true,
            showStartAndEnd: false,
            startText: "",
            endText: "",
            isProgressView: false,
            isPointerIcon: false,
            pointerIconCls: "icon-progress"
        };
    },

    render: function () {
        var style= {};
        var textCls = "";
        var pointerValuePercentage =  this.props.max > 0 ?  (this.props.value/this.props.max) * 100 === 100 ? 99 : (this.props.value/this.props.max) * 100 : 0;
        pointerValuePercentage = pointerValuePercentage > 100 ? 100 : pointerValuePercentage;
        if(pointerValuePercentage > 50) {
            textCls = "left-text";
        }
        var pointerStyles = {};
        if(document.dir && document.dir === "rtl") {
            pointerStyles.right = pointerValuePercentage+"%";
        } else {
            pointerStyles.left = pointerValuePercentage+"%";
        }

        var endTextClr = "";
        if(this.props.isProgressView){

            if(pointerValuePercentage > 70){
                endTextClr = "green-clr";
            }
            else if(pointerValuePercentage > 35){
                endTextClr = "yellow-clr";
            }else{
                endTextClr = "red-clr";
            }

            var progressStyle = {width : pointerValuePercentage+"%"}
        }

       return   <div className="score-meter">
           {this.props.showStartAndEnd ?
               <div className={"start-end-ctr"}>
                   <div className={"start-msg"}>{this.props.startText}</div>
                   <div className={"end-msg {0}".format(endTextClr)}>{this.props.endText}</div>
                </div> : ""}
                    <div className={"meter-bar {0}".format(this.props.isProgressView ? "progress-ctr" : "")} >
                        {this.props.isProgressView ? <div className={"progress-value {0}".format(endTextClr)} style={progressStyle}></div> : ""}
                    </div>
                    <div className={"values-ctr"} style={pointerStyles}>
                        {this.props.isPointerIcon ? <AppIcon isNewIcon={true} iconCls={this.props.pointerIconCls} ctrCls={"progress-icon {0}".format(endTextClr)}/> : <div className={"meter-value-pointer "} ></div>}
                        {this.props.showValueText ? <div className={"value-text {0}".format(textCls)} >{this.props.value}</div> : ""}
                    </div>
                </div>
    }
});
