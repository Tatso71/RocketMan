float storm_envelope(float front, float height) {
	float d = front-max(0.,-height);
	return smoothstep(-.6,.0,d)*(1.-smoothstep(.25,4.2,d));
}
