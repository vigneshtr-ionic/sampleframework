import { H } from 'highlight.run';
const initHighlight = (serverurl,projectId,urlBlocklist,shouldUseTracingOrigin) =>{
	var tracingOrigins =[new URL(serverurl).hostname,".*disprz.com"] ;
	if (!shouldUseTracingOrigin)
	{
		tracingOrigins = false;
	}
H.init(projectId, {
	serviceName: "DisprzMonolithWeb",
	tracingOrigins: tracingOrigins,
	networkRecording: {
		enabled: true,
		recordHeadersAndBody: true,
		urlBlocklist: urlBlocklist,
	},
});
}

export {initHighlight};
