Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

/*
Instructions to Consumer:

This component will display a set of radio options along with labels and any extra elements if needed.

There are two mandatory props 1.options array that would contain our set of options 2.value which is the value selected of the current group.

The options array should contain objects with following properties or structure

{
    value:"Actual value of the radio button which is used for differentiating the options",
    label:"This is a string, which will be displayed next to the radio button by default",
    content:"This should be a JSX element which will be displayed next to the label"
}
,
*/

SkilltronUI.util.RadioGroup = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        onChange: React.PropTypes.func, //This is the function which is mandatory for the radio button to toggle between the buttons,
        value: React.PropTypes.any.isRequired, //This corresponds to the state variable of the consumer which will toggle the radios, mandatory to work as expected
        options:React.PropTypes.array.isRequired //Array of options


    },

    getDefaultProps: function () {
        return {
            onChange: Utils.emptyFn,
            ctrCls: ""
        };
    },




    render: function () {
        var radiosToRender=[];

        radiosToRender=this.props.options.map(function(option,index){
            if(option.content){
                return this.getRadioElementWithContent(option,index);
            }else{
                return this.getRadioElementWithoutContent(option,index);
            }

        },this);

        return (
            <div className={"radio-group {0}".format(this.props.ctrCls)}>
               {radiosToRender}
            </div>
        );
    },

	getOptionChecker: function () {
		var optionChecker;
		if (typeof this.props.value === "object") {
			optionChecker = this.props.value.value;
		} else {
			optionChecker = this.props.value;
		}
		return optionChecker;
	},



    getRadioElementWithContent:function(option,index){
        var className=option.className || "";
        var contentClassName= option.contentClassName || "";
        var optionChecker=this.getOptionChecker();
        var isSelected = optionChecker === option.value;

        return (
            <div key={index} className={"radio-element radio-element-with-content {0} {1}".format(className, isSelected ? 'active' : '')}>
                <div className="radio-btn" onClick={this.props.onChange.bind(null,option)}>
                    {isSelected ? <div className="radio-highlight"></div> : ""}
                </div>
                <div className="radio-label" onClick={this.props.onChange.bind(null,option)}>
                    {option.label}
                </div>
                <div className={"radio-additional-content {0}".format(contentClassName)}>
                    {option.content}
                </div>
            </div>);

	},

	getRadioElementWithoutContent: function (option, index) {
		var className = option.className || "";
		var optionChecker = this.getOptionChecker();
        var isSelected = optionChecker === option.value;
		return (
			<div key={index} className={"radio-element radio-element-without-content {0} {1}".format(className, isSelected ? 'active' : '')}>
				<div className="radio-btn" onClick={this.props.onChange.bind(null, option)}>
					{isSelected ? <div className="radio-highlight"></div> : ""}
				</div>
				<div className="radio-label" onClick={this.props.onChange.bind(null,option)}>
					{option.label}
				</div>
			</div>);
    }



});